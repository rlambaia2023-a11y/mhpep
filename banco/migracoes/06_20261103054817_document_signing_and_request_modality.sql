-- Migração 20261103054817 · document_signing_and_request_modality
-- Verificação e assinatura ICP-Brasil dos documentos
alter table public.documents add column if not exists verify_code text unique default upper(substr(replace(gen_random_uuid()::text,'-',''),1,10));
update public.documents set verify_code = upper(substr(replace(gen_random_uuid()::text,'-',''),1,10)) where verify_code is null;
alter table public.documents add column if not exists content_hash text;
alter table public.documents add column if not exists signed_file_path text;
alter table public.documents add column if not exists signed_at timestamptz;
alter table public.documents add column if not exists signed_by uuid references auth.users(id) on delete set null;

-- Modalidade no pedido de consulta do paciente
alter table public.appointment_requests add column if not exists modality text not null default 'presencial' check (modality in ('presencial','online'));

-- Consulta pública de autenticidade (sem expor o conteúdo clínico)
create or replace function public.verify_document(p_code text) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'tipo', d.doc_type, 'emitido_em', d.created_at, 'profissional', d.professional_name,
    'conselho', (select coalesce(m.council,'') || '-' || coalesce(m.council_uf,'') || ' ' || coalesce(m.council_number,'') from public.clinic_members m where m.user_id = d.professional_id and m.clinic_id = d.clinic_id),
    'clinica', c.name, 'paciente_iniciais', (select string_agg(left(w,1), '') from regexp_split_to_table(p.name, '\s+') w where w ~ '^[[:alpha:]]' and lower(w) not in ('de','da','do','das','dos','e')),
    'hash', d.content_hash, 'assinado_icp', d.signed_file_path is not null, 'assinado_em', d.signed_at)
  from public.documents d join public.clinics c on c.id = d.clinic_id join public.patients p on p.id = d.patient_id
  where d.verify_code = upper(trim(p_code))
$$;
revoke all on function public.verify_document(text) from public;
grant execute on function public.verify_document(text) to anon, authenticated;

-- Armazenamento privado dos PDFs assinados: <clinic_id>/<document_id>.pdf
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('signed-docs', 'signed-docs', false, 10485760, array['application/pdf'])
on conflict (id) do nothing;

create policy "pepmh_signed_clinic_rw" on storage.objects for all to authenticated
  using (bucket_id = 'signed-docs' and (storage.foldername(name))[1]::uuid in (select public.my_clinical_clinic_ids()))
  with check (bucket_id = 'signed-docs' and (storage.foldername(name))[1]::uuid in (select public.my_clinical_clinic_ids()));
create policy "pepmh_signed_patient_read" on storage.objects for select to authenticated
  using (bucket_id = 'signed-docs' and exists (select 1 from public.documents d where d.signed_file_path = storage.objects.name and d.patient_id in (select public.my_patient_ids())));
;
