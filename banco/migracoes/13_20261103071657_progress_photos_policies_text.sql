-- Migração 20261103071657 · progress_photos_policies_text
alter policy progress_patient_insert on storage.objects with check (
  bucket_id = 'progress-photos' and (storage.foldername(name))[2] in (select x::text from public.my_patient_ids() x) and (storage.foldername(name))[1] in (select x::text from public.my_patient_clinic_ids() x));
alter policy progress_patient_read on storage.objects using (
  bucket_id = 'progress-photos' and (storage.foldername(name))[2] in (select x::text from public.my_patient_ids() x));
alter policy progress_clinic_read on storage.objects using (
  bucket_id = 'progress-photos' and (storage.foldername(name))[1] in (select x::text from public.my_clinical_clinic_ids() x));
;
