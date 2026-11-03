-- Migração 20261103012056 · public_booking_and_teleconsulta
-- Página pública da clínica
alter table public.clinics add column if not exists slug text unique check (slug ~ '^[a-z0-9][a-z0-9-]{2,40}$');
alter table public.clinics add column if not exists public_booking boolean not null default false;
alter table public.clinics add column if not exists booking_note text;
alter table public.clinics add column if not exists min_lead_hours int not null default 2 check (min_lead_hours between 0 and 168);

-- Perfil público e sala de vídeo do profissional
alter table public.clinic_members add column if not exists meet_url text check (meet_url is null or meet_url ~ '^https://');
alter table public.clinic_members add column if not exists bio text;
alter table public.clinic_members add column if not exists accepts_online boolean not null default true;
alter table public.clinic_members add column if not exists accepts_presencial boolean not null default true;
alter table public.clinic_members add column if not exists slot_min int not null default 30 check (slot_min between 10 and 240);
alter table public.clinic_members add column if not exists online_price numeric(12,2);

-- Horários de atendimento
create table public.availability (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  professional_id uuid not null references auth.users(id) on delete cascade,
  weekday int not null check (weekday between 0 and 6),
  start_time time not null, end_time time not null,
  modality text not null default 'ambos' check (modality in ('ambos','online','presencial')),
  created_at timestamptz not null default now(),
  check (end_time > start_time)
);
create index on public.availability(clinic_id, professional_id, weekday);
alter table public.availability enable row level security;
create policy "clinic_rw" on public.availability for all to authenticated using (clinic_id in (select public.my_clinic_ids())) with check (clinic_id in (select public.my_clinic_ids()));

-- Consulta online
alter table public.appointments add column if not exists modality text not null default 'presencial' check (modality in ('presencial','online'));
alter table public.appointments add column if not exists meeting_url text check (meeting_url is null or meeting_url ~ '^https://');
alter table public.appointments add column if not exists tele_consent_at timestamptz;
alter table public.appointments add column if not exists booked_by_patient boolean not null default false;
alter table public.appointments add column if not exists reason text;

-- Dados públicos da clínica (sem nada sensível)
create or replace function public.public_clinic(p_slug text) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'id', c.id, 'slug', c.slug, 'name', c.name, 'city', c.city, 'state', c.state, 'address', c.address, 'phone', c.phone, 'note', c.booking_note,
    'professionals', coalesce((select jsonb_agg(jsonb_build_object('user_id', m.user_id, 'full_name', m.full_name, 'council', m.council, 'council_number', m.council_number, 'council_uf', m.council_uf,
        'specialty', m.specialty, 'profession', m.profession, 'bio', m.bio, 'online', m.accepts_online and m.meet_url is not null, 'presencial', m.accepts_presencial, 'slot_min', m.slot_min, 'online_price', m.online_price) order by m.full_name)
      from public.clinic_members m where m.clinic_id = c.id and m.role in ('owner','dentista')
        and exists (select 1 from public.availability a where a.professional_id = m.user_id and a.clinic_id = c.id)), '[]'::jsonb))
  from public.clinics c where c.slug = lower(trim(p_slug)) and c.public_booking
$$;

-- Horários livres
create or replace function public.public_slots(p_slug text, p_professional uuid, p_from date, p_days int default 14)
returns table(starts_at timestamptz, modality text)
language plpgsql stable security definer set search_path = public as $$
declare c public.clinics; m public.clinic_members; d date; a record; t timestamptz; tend timestamptz; step interval;
begin
  select * into c from public.clinics where slug = lower(trim(p_slug)) and public_booking;
  if not found then return; end if;
  select * into m from public.clinic_members where clinic_id = c.id and user_id = p_professional and role in ('owner','dentista');
  if not found then return; end if;
  step := make_interval(mins => m.slot_min);
  for d in select generate_series(greatest(p_from, (now() at time zone 'America/Sao_Paulo')::date), least(p_from + least(greatest(p_days,1),31) - 1, (now() at time zone 'America/Sao_Paulo')::date + 60), interval '1 day')::date loop
    for a in select * from public.availability v where v.clinic_id = c.id and v.professional_id = m.user_id and v.weekday = extract(dow from d)::int order by v.start_time loop
      t := (d + a.start_time) at time zone 'America/Sao_Paulo';
      tend := (d + a.end_time) at time zone 'America/Sao_Paulo';
      while t + step <= tend loop
        if t >= now() + make_interval(hours => c.min_lead_hours)
           and not exists (select 1 from public.appointments x where x.professional_id = m.user_id and x.status not in ('cancelado','faltou') and x.starts_at < t + step and x.ends_at > t) then
          if a.modality in ('ambos','online') and m.accepts_online and m.meet_url is not null then starts_at := t; modality := 'online'; return next; end if;
          if a.modality in ('ambos','presencial') and m.accepts_presencial then starts_at := t; modality := 'presencial'; return next; end if;
        end if;
        t := t + step;
      end loop;
    end loop;
  end loop;
end $$;

-- Paciente se cadastra numa clínica pública
create or replace function public._self_patient(p_uid uuid, p_clinic uuid) returns uuid
language plpgsql security definer set search_path = public as $$
declare pid uuid; u auth.users;
begin
  select id into pid from public.patients where user_id = p_uid;
  if pid is not null then
    if not exists (select 1 from public.patients where id = pid and clinic_id = p_clinic) then raise exception 'Sua conta de paciente já está ligada a outra clínica.' using errcode = 'P0001'; end if;
    return pid;
  end if;
  select * into u from auth.users where id = p_uid;
  insert into public.patients(clinic_id, user_id, name, phone, email, birth_date, cpf, origin)
  values (p_clinic, p_uid, coalesce(nullif(u.raw_user_meta_data->>'full_name',''), split_part(u.email,'@',1)),
          nullif(regexp_replace(coalesce(u.raw_user_meta_data->>'phone',''), '\D', '', 'g'), ''), u.email,
          case when (u.raw_user_meta_data->>'birth_date') ~ '^\d{4}-\d{2}-\d{2}$' then (u.raw_user_meta_data->>'birth_date')::date end,
          nullif(regexp_replace(coalesce(u.raw_user_meta_data->>'cpf',''), '\D', '', 'g'), ''), 'Agendamento online')
  returning id into pid;
  return pid;
end $$;
revoke all on function public._self_patient(uuid, uuid) from public, anon, authenticated;

-- Agendar
create or replace function public.book_appointment(p_slug text, p_professional uuid, p_start timestamptz, p_modality text, p_reason text, p_consent boolean)
returns jsonb language plpgsql security definer set search_path = public as $$
declare c public.clinics; m public.clinic_members; pid uuid; aid uuid;
begin
  if auth.uid() is null then raise exception 'Entre na sua conta para agendar.' using errcode = 'P0001'; end if;
  select * into c from public.clinics where slug = lower(trim(p_slug)) and public_booking;
  if not found then raise exception 'Agendamento online indisponível para esta clínica.' using errcode = 'P0001'; end if;
  if exists (select 1 from public.clinic_members where clinic_id = c.id and user_id = auth.uid()) then raise exception 'Profissionais da clínica agendam pela agenda interna.' using errcode = 'P0001'; end if;
  select * into m from public.clinic_members where clinic_id = c.id and user_id = p_professional and role in ('owner','dentista');
  if not found then raise exception 'Profissional não encontrado.' using errcode = 'P0001'; end if;
  if p_modality = 'online' and not coalesce(p_consent, false) then raise exception 'Para a consulta online é preciso aceitar o termo de consentimento.' using errcode = 'P0001'; end if;
  perform pg_advisory_xact_lock(hashtext(p_professional::text));
  if not exists (select 1 from public.public_slots(p_slug, p_professional, (p_start at time zone 'America/Sao_Paulo')::date, 1) s where s.starts_at = p_start and s.modality = p_modality) then
    raise exception 'Esse horário acabou de ser ocupado ou não está disponível. Escolha outro.' using errcode = 'P0001';
  end if;
  pid := public._self_patient(auth.uid(), c.id);
  if (select count(*) from public.appointments where patient_id = pid and booked_by_patient and starts_at > now() and status not in ('cancelado','faltou')) >= 3 then
    raise exception 'Você já tem 3 consultas futuras marcadas. Cancele uma para marcar outra.' using errcode = 'P0001';
  end if;
  insert into public.appointments(clinic_id, patient_id, professional_id, starts_at, ends_at, status, kind, modality, meeting_url, tele_consent_at, booked_by_patient, reason)
  values (c.id, pid, m.user_id, p_start, p_start + make_interval(mins => m.slot_min), 'agendado', case when p_modality = 'online' then 'teleconsulta' else 'consulta' end,
          p_modality, case when p_modality = 'online' then m.meet_url end, case when p_modality = 'online' then now() end, true, nullif(trim(p_reason),''))
  returning id into aid;
  return jsonb_build_object('appointment_id', aid, 'patient_id', pid, 'meeting_url', case when p_modality = 'online' then m.meet_url end);
end $$;

-- Paciente cancela a própria consulta
create or replace function public.cancel_my_appointment(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  update public.appointments set status = 'cancelado', notes = coalesce(notes || ' · ', '') || 'Cancelada pelo paciente'
   where id = p_id and patient_id in (select public.my_patient_ids()) and starts_at > now() + interval '2 hours' and status in ('agendado','confirmado');
  if not found then raise exception 'Não foi possível cancelar (faltam menos de 2 horas ou a consulta não é sua). Fale com a clínica.' using errcode = 'P0001'; end if;
end $$;

revoke all on function public.public_clinic(text), public.public_slots(text, uuid, date, int), public.book_appointment(text, uuid, timestamptz, text, text, boolean), public.cancel_my_appointment(uuid) from public;
grant execute on function public.public_clinic(text), public.public_slots(text, uuid, date, int) to anon, authenticated;
grant execute on function public.book_appointment(text, uuid, timestamptz, text, text, boolean), public.cancel_my_appointment(uuid) to authenticated;

-- Cadastro via página pública cria a ficha do paciente na hora
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare cid uuid; meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb); prof text;
begin
  if coalesce(meta->>'invite_code','') <> '' then
    perform public._join_clinic(new.id, meta->>'invite_code', meta->>'full_name', meta->>'council_number', meta->>'council_uf');
    return new;
  end if;
  if coalesce(meta->>'patient_code','') <> '' then
    perform public._link_patient(new.id, meta->>'patient_code');
    return new;
  end if;
  if coalesce(meta->>'book_slug','') <> '' then
    select id into cid from public.clinics where slug = lower(trim(meta->>'book_slug')) and public_booking;
    if cid is null then raise exception 'Clínica não encontrada para agendamento.' using errcode = 'P0001'; end if;
    perform public._self_patient(new.id, cid);
    return new;
  end if;

  prof := case when meta->>'profession' in ('odontologia','medicina','outra') then meta->>'profession' else 'odontologia' end;
  insert into public.clinics(name) values (coalesce(nullif(meta->>'clinic_name',''), 'Meu Consultório')) returning id into cid;
  insert into public.clinic_members(clinic_id, user_id, role, profession, full_name, council, council_number, council_uf)
  values (cid, new.id, 'owner', prof, coalesce(meta->>'full_name',''), case prof when 'medicina' then 'CRM' when 'odontologia' then 'CRO' else null end, meta->>'council_number', meta->>'council_uf');
  insert into public.insurances(clinic_id, name) values (cid, 'Particular');
  if prof = 'medicina' then
    insert into public.procedures(clinic_id, name, category, duration_min, material_cost, hour_cost, price) values
     (cid,'Consulta','Clínica médica',30,0,150,250),(cid,'Retorno','Clínica médica',20,0,150,0),(cid,'Teleconsulta','Clínica médica',30,0,150,200),
     (cid,'Eletrocardiograma','Exames',20,15,150,120),(cid,'Pequeno procedimento ambulatorial','Procedimentos',40,40,150,350),(cid,'Aplicação de medicação','Procedimentos',20,10,150,80);
    insert into public.document_templates(clinic_id, doc_type, title, content) values
     (cid,'atestado','Atestado médico','<p>Atesto, para os devidos fins, que o(a) paciente <b>{paciente}</b> foi atendido(a) nesta data e necessita de afastamento de suas atividades por ___ dia(s), a partir de hoje.</p><p>CID-10: ______ (incluído com autorização do paciente)</p>'),
     (cid,'atestado','Atestado de comparecimento','<p>Atesto que o(a) paciente <b>{paciente}</b> esteve em consulta médica nesta data, no período das ____ às ____ horas.</p>'),
     (cid,'exames','Exames laboratoriais de rotina','<p>Solicito:</p><ul><li>Hemograma completo</li><li>Glicemia de jejum</li><li>Hemoglobina glicada</li><li>Colesterol total e frações</li><li>Triglicerídeos</li><li>Creatinina</li><li>TSH</li></ul><p>Indicação clínica: check-up.</p>'),
     (cid,'carta','Encaminhamento a especialista','<p>Ao(À) colega especialista em __________,</p><p>Encaminho o(a) paciente <b>{paciente}</b> para avaliação e conduta.</p><p>Resumo: ____________________________________</p><p>Agradeço a atenção.</p>');
  else
    insert into public.procedures(clinic_id, name, category, duration_min, material_cost, hour_cost, price) values
     (cid,'Consulta / Avaliação','Clínica geral',30,5,120,150),(cid,'Teleconsulta odontológica','Clínica geral',30,0,120,120),(cid,'Profilaxia e raspagem supragengival','Periodontia',45,25,120,220),
     (cid,'Restauração em resina – 1 face','Dentística',40,35,120,250),(cid,'Restauração em resina – 2 faces','Dentística',50,45,120,320),
     (cid,'Exodontia simples','Cirurgia',40,30,120,280),(cid,'Tratamento endodôntico – unirradicular','Endodontia',60,60,120,750),
     (cid,'Tratamento endodôntico – multirradicular','Endodontia',90,90,120,1200),(cid,'Clareamento de consultório','Estética',90,180,120,900),
     (cid,'Coroa cerâmica','Prótese',60,450,120,1800),(cid,'Aplicação tópica de flúor','Prevenção',15,8,120,80);
    insert into public.document_templates(clinic_id, doc_type, title, content) values
     (cid,'receituario','Analgesia pós-exodontia','<p><b>Uso oral</b></p><p>1. Dipirona sódica 500 mg ———— 12 comprimidos<br>Tomar 1 comprimido de 6 em 6 horas, em caso de dor, por até 3 dias.</p>'),
     (cid,'receituario','Antibioticoterapia – amoxicilina','<p><b>Uso oral</b></p><p>1. Amoxicilina 500 mg ———— 21 cápsulas<br>Tomar 1 cápsula de 8 em 8 horas por 7 dias.</p>'),
     (cid,'receituario','Bochecho com clorexidina','<p><b>Uso tópico</b></p><p>1. Digluconato de clorexidina 0,12% ———— 1 frasco<br>Bochechar 15 mL por 1 minuto, de 12 em 12 horas, por 7 dias. Não engolir.</p>'),
     (cid,'atestado','Atestado de comparecimento','<p>Atesto, para os devidos fins, que o(a) paciente <b>{paciente}</b> esteve sob atendimento odontológico nesta data, no período das ____ às ____ horas.</p>'),
     (cid,'atestado','Afastamento','<p>Atesto que o(a) paciente <b>{paciente}</b> necessita de afastamento de suas atividades por ___ dia(s), a partir desta data, por motivo de tratamento odontológico.</p><p>CID: ______</p>'),
     (cid,'exames','Radiografia panorâmica','<p>Solicito:</p><p>• Radiografia panorâmica</p><p>Indicação clínica: avaliação geral.</p>');
  end if;
  return new;
end $$;
revoke execute on function public.handle_new_user() from public, anon, authenticated;
;
