-- Migração 20261103011819 · multi_roles_and_patient_portal
-- 1. Profissão de cada membro
alter table public.clinic_members add column if not exists profession text not null default 'odontologia'
  check (profession in ('odontologia','medicina','outra'));

-- 2. Convites de equipe
create table public.clinic_invites (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  code text not null unique default upper(substr(replace(gen_random_uuid()::text,'-',''),1,8)),
  role text not null default 'dentista' check (role in ('dentista','secretaria')),
  profession text not null default 'odontologia' check (profession in ('odontologia','medicina','outra')),
  label text,
  created_by uuid references auth.users(id) on delete set null,
  used_by uuid references auth.users(id) on delete set null,
  used_at timestamptz,
  expires_at timestamptz not null default now() + interval '14 days',
  created_at timestamptz not null default now()
);
create index on public.clinic_invites(clinic_id);

-- 3. Vínculo paciente <-> conta de acesso
alter table public.patients add column if not exists user_id uuid unique references auth.users(id) on delete set null;
alter table public.patients add column if not exists portal_code text unique;

-- 4. Sinais vitais e CID na evolução
create table public.vitals (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  measured_at timestamptz not null default now(),
  pa_sis int check (pa_sis between 40 and 300), pa_dia int check (pa_dia between 20 and 200),
  fc int check (fc between 20 and 250), fr int check (fr between 4 and 80),
  temp numeric(4,1) check (temp between 30 and 45), spo2 int check (spo2 between 50 and 100),
  peso numeric(5,1) check (peso between 0.5 and 400), altura numeric(4,2) check (altura between 0.3 and 2.5),
  glicemia int check (glicemia between 10 and 1000),
  notes text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
create index on public.vitals(patient_id, measured_at desc);
alter table public.evolutions add column if not exists cid text;

-- 5. Pedidos de consulta feitos pelo paciente
create table public.appointment_requests (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  professional_id uuid references auth.users(id) on delete set null,
  preferred_date date,
  period text not null default 'qualquer' check (period in ('manha','tarde','noite','qualquer')),
  reason text,
  status text not null default 'pendente' check (status in ('pendente','agendado','recusado','cancelado')),
  response text,
  created_at timestamptz not null default now()
);
create index on public.appointment_requests(clinic_id, status);

-- 6. Funções auxiliares de permissão
create or replace function public.my_clinical_clinic_ids() returns setof uuid
language sql stable security definer set search_path = public as $$
  select clinic_id from public.clinic_members where user_id = auth.uid() and role in ('owner','dentista')
$$;
create or replace function public.my_patient_ids() returns setof uuid
language sql stable security definer set search_path = public as $$
  select id from public.patients where user_id = auth.uid()
$$;
create or replace function public.my_patient_clinic_ids() returns setof uuid
language sql stable security definer set search_path = public as $$
  select clinic_id from public.patients where user_id = auth.uid()
$$;
revoke all on function public.my_clinical_clinic_ids(), public.my_patient_ids(), public.my_patient_clinic_ids() from public, anon;
grant execute on function public.my_clinical_clinic_ids(), public.my_patient_ids(), public.my_patient_clinic_ids() to authenticated;

-- 7. RLS das novas tabelas
alter table public.vitals enable row level security;
create policy "clinic_rw" on public.vitals for all to authenticated using (clinic_id in (select public.my_clinical_clinic_ids())) with check (clinic_id in (select public.my_clinical_clinic_ids()));
create policy "patient_read" on public.vitals for select to authenticated using (patient_id in (select public.my_patient_ids()));

alter table public.appointment_requests enable row level security;
create policy "clinic_rw" on public.appointment_requests for all to authenticated using (clinic_id in (select public.my_clinic_ids())) with check (clinic_id in (select public.my_clinic_ids()));
create policy "patient_read" on public.appointment_requests for select to authenticated using (patient_id in (select public.my_patient_ids()));
create policy "patient_insert" on public.appointment_requests for insert to authenticated
  with check (patient_id in (select public.my_patient_ids()) and clinic_id in (select public.my_patient_clinic_ids()) and status = 'pendente');
create policy "patient_cancel" on public.appointment_requests for update to authenticated
  using (patient_id in (select public.my_patient_ids()) and status = 'pendente')
  with check (patient_id in (select public.my_patient_ids()) and status = 'cancelado');

alter table public.clinic_invites enable row level security;
create policy "members_read" on public.clinic_invites for select to authenticated using (clinic_id in (select public.my_clinic_ids()));
create policy "owner_write" on public.clinic_invites for all to authenticated
  using (clinic_id in (select clinic_id from public.clinic_members where user_id = auth.uid() and role = 'owner'))
  with check (clinic_id in (select clinic_id from public.clinic_members where user_id = auth.uid() and role = 'owner'));

-- 8. Conteúdo clínico só para profissionais (secretária não vê)
alter policy "clinic_rw" on public.anamneses using (clinic_id in (select public.my_clinical_clinic_ids())) with check (clinic_id in (select public.my_clinical_clinic_ids()));
alter policy "clinic_rw" on public.evolutions using (clinic_id in (select public.my_clinical_clinic_ids())) with check (clinic_id in (select public.my_clinical_clinic_ids()));
alter policy "clinic_rw" on public.odontogram using (clinic_id in (select public.my_clinical_clinic_ids())) with check (clinic_id in (select public.my_clinical_clinic_ids()));
alter policy "clinic_rw" on public.documents using (clinic_id in (select public.my_clinical_clinic_ids())) with check (clinic_id in (select public.my_clinical_clinic_ids()));

-- 9. O que o paciente enxerga
create policy "patient_self_read" on public.patients for select to authenticated using (user_id = auth.uid());
create policy "patient_self_update" on public.patients for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "patient_read" on public.appointments for select to authenticated using (patient_id in (select public.my_patient_ids()));
create policy "patient_read" on public.documents for select to authenticated using (patient_id in (select public.my_patient_ids()));
create policy "patient_read" on public.return_alerts for select to authenticated using (patient_id in (select public.my_patient_ids()));
create policy "patient_read" on public.treatment_plans for select to authenticated using (patient_id in (select public.my_patient_ids()));
create policy "patient_read" on public.treatment_items for select to authenticated using (plan_id in (select id from public.treatment_plans where patient_id in (select public.my_patient_ids())));
create policy "patient_read" on public.finance_entries for select to authenticated using (kind = 'receita' and patient_id in (select public.my_patient_ids()));
create policy "patient_read" on public.anamneses for select to authenticated using (patient_id in (select public.my_patient_ids()));
create policy "patient_insert" on public.anamneses for insert to authenticated
  with check (patient_id in (select public.my_patient_ids()) and clinic_id in (select public.my_patient_clinic_ids()));
create policy "patient_clinic_read" on public.clinics for select to authenticated using (id in (select public.my_patient_clinic_ids()));

-- paciente só altera dados de contato do próprio cadastro
create or replace function public.protect_patient_self() returns trigger
language plpgsql security definer set search_path = public as $$
declare n public.patients;
begin
  if auth.uid() is not null and not exists (select 1 from public.clinic_members m where m.clinic_id = old.clinic_id and m.user_id = auth.uid()) then
    n := new; new := old;
    new.phone := n.phone; new.email := n.email; new.zip := n.zip; new.address := n.address; new.city := n.city; new.state := n.state;
  end if;
  return new;
end $$;
revoke execute on function public.protect_patient_self() from public, anon, authenticated;
create trigger trg_protect_patient_self before update on public.patients for each row execute function public.protect_patient_self();

-- profissionais visíveis ao paciente (sem CPF)
create or replace function public.clinic_professionals() returns table(user_id uuid, full_name text, council text, council_number text, council_uf text, specialty text, profession text)
language sql stable security definer set search_path = public as $$
  select m.user_id, m.full_name, m.council, m.council_number, m.council_uf, m.specialty, m.profession
  from public.clinic_members m
  where m.role in ('owner','dentista') and (m.clinic_id in (select public.my_patient_clinic_ids()) or m.clinic_id in (select public.my_clinic_ids()))
$$;
revoke all on function public.clinic_professionals() from public, anon;
grant execute on function public.clinic_professionals() to authenticated;

-- 10. Entrar numa clínica por convite / vincular conta de paciente
create or replace function public._join_clinic(p_uid uuid, p_code text, p_name text, p_council_number text, p_council_uf text) returns uuid
language plpgsql security definer set search_path = public as $$
declare inv public.clinic_invites;
begin
  select * into inv from public.clinic_invites where code = upper(trim(p_code)) and used_at is null and expires_at > now() for update;
  if not found then raise exception 'Convite inválido ou expirado' using errcode = 'P0001'; end if;
  insert into public.clinic_members(clinic_id, user_id, role, profession, full_name, council, council_number, council_uf)
  values (inv.clinic_id, p_uid, inv.role, inv.profession, coalesce(p_name,''), case inv.profession when 'medicina' then 'CRM' when 'odontologia' then 'CRO' else null end, p_council_number, p_council_uf)
  on conflict (clinic_id, user_id) do nothing;
  update public.clinic_invites set used_by = p_uid, used_at = now() where id = inv.id;
  return inv.clinic_id;
end $$;
create or replace function public._link_patient(p_uid uuid, p_code text) returns uuid
language plpgsql security definer set search_path = public as $$
declare pid uuid;
begin
  if exists (select 1 from public.patients where user_id = p_uid) then raise exception 'Esta conta já está vinculada a um paciente' using errcode = 'P0001'; end if;
  update public.patients set user_id = p_uid, portal_code = null where portal_code = upper(trim(p_code)) and user_id is null returning id into pid;
  if pid is null then raise exception 'Código de acesso inválido ou já utilizado' using errcode = 'P0001'; end if;
  return pid;
end $$;
revoke all on function public._join_clinic(uuid,text,text,text,text), public._link_patient(uuid,text) from public, anon, authenticated;

create or replace function public.accept_invite(p_code text) returns uuid
language plpgsql security definer set search_path = public as $$
declare nm text;
begin
  if auth.uid() is null then raise exception 'Faça login primeiro'; end if;
  select raw_user_meta_data->>'full_name' into nm from auth.users where id = auth.uid();
  return public._join_clinic(auth.uid(), p_code, nm, null, null);
end $$;
create or replace function public.link_patient_account(p_code text) returns uuid
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Faça login primeiro'; end if;
  return public._link_patient(auth.uid(), p_code);
end $$;
revoke all on function public.accept_invite(text), public.link_patient_account(text) from public, anon;
grant execute on function public.accept_invite(text), public.link_patient_account(text) to authenticated;

-- 11. Cadastro: convite de equipe, paciente ou clínica nova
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
     (cid,'Consulta / Avaliação','Clínica geral',30,5,120,150),(cid,'Profilaxia e raspagem supragengival','Periodontia',45,25,120,220),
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
