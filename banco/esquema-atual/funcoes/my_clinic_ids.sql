CREATE OR REPLACE FUNCTION public.my_clinic_ids()
 RETURNS SETOF uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select clinic_id from public.clinic_members where user_id = auth.uid()
$function$;

