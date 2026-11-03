CREATE OR REPLACE FUNCTION public.book_appointment(p_slug text, p_professional uuid, p_start timestamp with time zone, p_modality text, p_reason text, p_consent boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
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
end $function$;

