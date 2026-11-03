CREATE OR REPLACE FUNCTION public.my_clinical_clinic_ids()
 RETURNS SETOF uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select clinic_id from public.clinic_members where user_id = auth.uid() and role in ('owner','dentista')
$function$;

