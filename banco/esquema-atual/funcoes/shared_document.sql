CREATE OR REPLACE FUNCTION public.shared_document(p_token text)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select jsonb_build_object(
    'doc', jsonb_build_object('id', d.id, 'doc_type', d.doc_type, 'rx_type', d.rx_type, 'content', d.content, 'no_date', d.no_date, 'created_at', d.created_at,
                              'verify_code', d.verify_code, 'signed', d.signed_file_path is not null, 'professional_name', d.professional_name),
    'patient', jsonb_build_object('name', p.name, 'address', p.address, 'city', p.city, 'state', p.state),
    'prof', (select jsonb_build_object('full_name', m.full_name, 'council', m.council, 'council_number', m.council_number, 'council_uf', m.council_uf, 'specialty', m.specialty, 'profession', m.profession)
             from public.clinic_members m where m.user_id = d.professional_id and m.clinic_id = d.clinic_id),
    'clinic', jsonb_build_object('name', c.name, 'address', c.address, 'city', c.city, 'state', c.state, 'phone', c.phone, 'email', c.email, 'cnpj', c.cnpj, 'logo_url', c.logo_url))
  from public.documents d join public.patients p on p.id = d.patient_id join public.clinics c on c.id = d.clinic_id
  where d.share_token = p_token and length(p_token) >= 24 and (d.share_expires_at is null or d.share_expires_at > now())
$function$;

