CREATE OR REPLACE FUNCTION public.cancel_my_appointment(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  update public.appointments set status = 'cancelado', notes = coalesce(notes || ' · ', '') || 'Cancelada pelo paciente'
   where id = p_id and patient_id in (select public.my_patient_ids()) and starts_at > now() + interval '2 hours' and status in ('agendado','confirmado');
  if not found then raise exception 'Não foi possível cancelar (faltam menos de 2 horas ou a consulta não é sua). Fale com a clínica.' using errcode = 'P0001'; end if;
end $function$;

