CREATE OR REPLACE FUNCTION public._link_patient(p_uid uuid, p_code text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare pid uuid;
begin
  if exists (select 1 from public.patients where user_id = p_uid) then raise exception 'Esta conta já está vinculada a um paciente' using errcode = 'P0001'; end if;
  update public.patients set user_id = p_uid, portal_code = null where portal_code = upper(trim(p_code)) and user_id is null returning id into pid;
  if pid is null then raise exception 'Código de acesso inválido ou já utilizado' using errcode = 'P0001'; end if;
  return pid;
end $function$;

