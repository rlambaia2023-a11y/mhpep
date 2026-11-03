CREATE OR REPLACE FUNCTION public.verify_document(p_code text)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select jsonb_build_object(
    'tipo', d.doc_type, 'emitido_em', d.created_at, 'profissional', d.professional_name,
    'conselho', (select coalesce(m.council,'') || '-' || coalesce(m.council_uf,'') || ' ' || coalesce(m.council_number,'') from public.clinic_members m where m.user_id = d.professional_id and m.clinic_id = d.clinic_id),
    'clinica', c.name, 'paciente_iniciais', (select string_agg(left(w,1), '') from regexp_split_to_table(p.name, '\s+') w where w ~ '^[[:alpha:]]' and lower(w) not in ('de','da','do','das','dos','e')),
    'hash', d.content_hash, 'assinado_icp', d.signed_file_path is not null, 'assinado_em', d.signed_at)
  from public.documents d join public.clinics c on c.id = d.clinic_id join public.patients p on p.id = d.patient_id
  where d.verify_code = upper(trim(p_code))
$function$;

