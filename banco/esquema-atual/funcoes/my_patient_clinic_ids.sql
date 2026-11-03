CREATE OR REPLACE FUNCTION public.my_patient_clinic_ids()
 RETURNS SETOF uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select clinic_id from public.patients where user_id = auth.uid()
$function$;

