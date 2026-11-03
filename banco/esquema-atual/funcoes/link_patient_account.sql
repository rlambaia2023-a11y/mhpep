CREATE OR REPLACE FUNCTION public.link_patient_account(p_code text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if auth.uid() is null then raise exception 'Faça login primeiro'; end if;
  return public._link_patient(auth.uid(), p_code);
end $function$;

