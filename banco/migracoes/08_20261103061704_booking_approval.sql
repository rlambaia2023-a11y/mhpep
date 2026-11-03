-- Migração 20261103061704 · booking_approval
alter table public.clinics add column if not exists booking_requires_approval boolean not null default false;
alter table public.appointments add column if not exists approval text check (approval in ('pendente','aprovado','recusado'));

-- online liberado quando há sala fixa OU quando a clínica aprova cada consulta (o link vai na aprovação)
create or replace function public.public_clinic(p_slug text) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'id', c.id, 'slug', c.slug, 'name', c.name, 'city', c.city, 'state', c.state, 'address', c.address, 'phone', c.phone, 'note', c.booking_note, 'logo_url', c.logo_url,
    'requires_approval', c.booking_requires_approval,
    'professionals', coalesce((select jsonb_agg(jsonb_build_object('user_id', m.user_id, 'full_name', m.full_name, 'council', m.council, 'council_number', m.council_number, 'council_uf', m.council_uf,
        'specialty', m.specialty, 'profession', m.profession, 'bio', m.bio, 'online', m.accepts_online and (m.meet_url is not null or c.booking_requires_approval), 'presencial', m.accepts_presencial, 'slot_min', m.slot_min, 'online_price', m.online_price) order by m.full_name)
      from public.clinic_members m where m.clinic_id = c.id and m.role in ('owner','dentista')
        and exists (select 1 from public.availability a where a.professional_id = m.user_id and a.clinic_id = c.id)), '[]'::jsonb))
  from public.clinics c where c.slug = lower(trim(p_slug)) and c.public_booking
$$;

create or replace function public.public_slots(p_slug text, p_professional uuid, p_from date, p_days int default 14)
returns table(starts_at timestamptz, modality text)
language plpgsql stable security definer set search_path = public as $$
declare c public.clinics; m public.clinic_members; d date; a record; t timestamptz; tend timestamptz; step interval; online_ok boolean;
begin
  select * into c from public.clinics where slug = lower(trim(p_slug)) and public_booking;
  if not found then return; end if;
  select * into m from public.clinic_members where clinic_id = c.id and user_id = p_professional and role in ('owner','dentista');
  if not found then return; end if;
  step := make_interval(mins => m.slot_min);
  online_ok := m.accepts_online and (m.meet_url is not null or c.booking_requires_approval);
  for d in select generate_series(greatest(p_from, (now() at time zone 'America/Sao_Paulo')::date), least(p_from + least(greatest(p_days,1),31) - 1, (now() at time zone 'America/Sao_Paulo')::date + 60), interval '1 day')::date loop
    for a in select * from public.availability v where v.clinic_id = c.id and v.professional_id = m.user_id and v.weekday = extract(dow from d)::int order by v.start_time loop
      t := (d + a.start_time) at time zone 'America/Sao_Paulo';
      tend := (d + a.end_time) at time zone 'America/Sao_Paulo';
      while t + step <= tend loop
        if t >= now() + make_interval(hours => c.min_lead_hours)
           and not exists (select 1 from public.appointments x where x.professional_id = m.user_id and x.status not in ('cancelado','faltou') and x.starts_at < t + step and x.ends_at > t) then
          if a.modality in ('ambos','online') and online_ok then starts_at := t; modality := 'online'; return next; end if;
          if a.modality in ('ambos','presencial') and m.accepts_presencial then starts_at := t; modality := 'presencial'; return next; end if;
        end if;
        t := t + step;
      end loop;
    end loop;
  end loop;
end $$;

create or replace function public.book_appointment(p_slug text, p_professional uuid, p_start timestamptz, p_modality text, p_reason text, p_consent boolean)
returns jsonb language plpgsql security definer set search_path = public as $$
declare c public.clinics; m public.clinic_members; pid uuid; aid uuid; pend boolean;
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
  pend := c.booking_requires_approval;
  insert into public.appointments(clinic_id, patient_id, professional_id, starts_at, ends_at, status, kind, modality, meeting_url, tele_consent_at, booked_by_patient, reason, approval)
  values (c.id, pid, m.user_id, p_start, p_start + make_interval(mins => m.slot_min), 'agendado', case when p_modality = 'online' then 'teleconsulta' else 'consulta' end,
          p_modality, case when p_modality = 'online' and not pend then m.meet_url end, case when p_modality = 'online' then now() end, true, nullif(trim(p_reason),''),
          case when pend then 'pendente' end)
  returning id into aid;
  return jsonb_build_object('appointment_id', aid, 'patient_id', pid, 'pending', pend, 'meeting_url', case when p_modality = 'online' and not pend then m.meet_url end);
end $$;

-- configura a agenda da Dra. Mayara
do $$
declare cid uuid; uid uuid;
begin
  select m.clinic_id, m.user_id into cid, uid from public.clinic_members m join auth.users u on u.id = m.user_id where u.email = 'mh.cuidarsaude@gmail.com' and m.role = 'owner';
  update public.clinics set public_booking = true, booking_requires_approval = true, min_lead_hours = 2,
    booking_note = 'Teleconsultas todos os dias, com duração de até 30 minutos. Cada agendamento é confirmado pela Dra. Mayara; o link da consulta chega na sua área do paciente após a aprovação.'
    where id = cid;
  update public.clinic_members set accepts_online = true, accepts_presencial = false, slot_min = 30 where user_id = uid;
  insert into public.availability(clinic_id, professional_id, weekday, start_time, end_time, modality)
  select cid, uid, w, time '08:00', time '19:00', 'online' from generate_series(0,6) w
  where not exists (select 1 from public.availability a where a.professional_id = uid);
end $$;
;
