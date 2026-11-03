CREATE OR REPLACE FUNCTION public.clinic_professionals()
 RETURNS TABLE(user_id uuid, full_name text, council text, council_number text, council_uf text, specialty text, profession text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select m.user_id, m.full_name, m.council, m.council_number, m.council_uf, m.specialty, m.profession
  from public.clinic_members m
  where m.role in ('owner','dentista') and (m.clinic_id in (select public.my_patient_clinic_ids()) or m.clinic_id in (select public.my_clinic_ids()))
$function$;

