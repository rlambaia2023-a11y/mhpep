CREATE OR REPLACE FUNCTION public.protect_member_fields()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
begin
  if auth.role() = 'authenticated' and (new.role is distinct from old.role or new.clinic_id is distinct from old.clinic_id or new.user_id is distinct from old.user_id) then
    raise exception 'Não é permitido alterar papel ou vínculo da clínica.';
  end if;
  return new;
end $function$;

