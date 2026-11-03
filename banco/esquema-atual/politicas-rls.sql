create policy "clinic_rw" on public.anamneses as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids)));

create policy "patient_insert" on public.anamneses as permissive for insert to authenticated
  with check (((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)) AND (clinic_id IN ( SELECT my_patient_clinic_ids() AS my_patient_clinic_ids))));

create policy "patient_read" on public.anamneses as permissive for select to authenticated
  using ((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)));

create policy "clinic_rw" on public.appointment_requests as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "patient_cancel" on public.appointment_requests as permissive for update to authenticated
  using (((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)) AND (status = 'pendente'::text)))
  with check (((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)) AND (status = 'cancelado'::text)));

create policy "patient_insert" on public.appointment_requests as permissive for insert to authenticated
  with check (((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)) AND (clinic_id IN ( SELECT my_patient_clinic_ids() AS my_patient_clinic_ids)) AND (status = 'pendente'::text)));

create policy "patient_read" on public.appointment_requests as permissive for select to authenticated
  using ((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)));

create policy "clinic_rw" on public.appointments as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "patient_read" on public.appointments as permissive for select to authenticated
  using ((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)));

create policy "clinic_rw" on public.availability as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "clinic_rw" on public.campaigns as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "owner_rw" on public.clinic_integrations as permissive for all to authenticated
  using ((EXISTS ( SELECT 1
   FROM clinic_members m
  WHERE ((m.clinic_id = clinic_integrations.clinic_id) AND (m.user_id = auth.uid()) AND (m.role = 'owner'::text)))))
  with check ((EXISTS ( SELECT 1
   FROM clinic_members m
  WHERE ((m.clinic_id = clinic_integrations.clinic_id) AND (m.user_id = auth.uid()) AND (m.role = 'owner'::text)))));

create policy "members_read" on public.clinic_invites as permissive for select to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "owner_write" on public.clinic_invites as permissive for all to authenticated
  using ((clinic_id IN ( SELECT clinic_members.clinic_id
   FROM clinic_members
  WHERE ((clinic_members.user_id = auth.uid()) AND (clinic_members.role = 'owner'::text)))))
  with check ((clinic_id IN ( SELECT clinic_members.clinic_id
   FROM clinic_members
  WHERE ((clinic_members.user_id = auth.uid()) AND (clinic_members.role = 'owner'::text)))));

create policy "members_read" on public.clinic_members as permissive for select to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "members_update_self" on public.clinic_members as permissive for update to authenticated
  using ((user_id = auth.uid()))
  with check ((user_id = auth.uid()));

create policy "clinic_read" on public.clinics as permissive for select to authenticated
  using ((id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "clinic_update" on public.clinics as permissive for update to authenticated
  using ((id IN ( SELECT clinic_members.clinic_id
   FROM clinic_members
  WHERE ((clinic_members.user_id = auth.uid()) AND (clinic_members.role = 'owner'::text)))))
  with check ((id IN ( SELECT clinic_members.clinic_id
   FROM clinic_members
  WHERE ((clinic_members.user_id = auth.uid()) AND (clinic_members.role = 'owner'::text)))));

create policy "patient_clinic_read" on public.clinics as permissive for select to authenticated
  using ((id IN ( SELECT my_patient_clinic_ids() AS my_patient_clinic_ids)));

create policy "clinic_rw" on public.crm_leads as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "clinic_rw" on public.document_templates as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "clinic_rw" on public.documents as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids)));

create policy "patient_read" on public.documents as permissive for select to authenticated
  using ((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)));

create policy "clinic_rw" on public.dose_logs as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "patient_read" on public.dose_logs as permissive for select to authenticated
  using ((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)));

create policy "clinic_rw" on public.evolutions as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids)));

create policy "clinic_rw" on public.finance_entries as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "patient_read" on public.finance_entries as permissive for select to authenticated
  using (((kind = 'receita'::text) AND (patient_id IN ( SELECT my_patient_ids() AS my_patient_ids))));

create policy "clinic_rw" on public.ideas as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "clinic_rw" on public.insurances as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "clinic_rw" on public.odontogram as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids)));

create policy "clinic_rw" on public.patients as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "patient_self_read" on public.patients as permissive for select to authenticated
  using ((user_id = auth.uid()));

create policy "patient_self_update" on public.patients as permissive for update to authenticated
  using ((user_id = auth.uid()))
  with check ((user_id = auth.uid()));

create policy "clinic_rw" on public.procedures as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "clinic_rw" on public.return_alerts as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "patient_read" on public.return_alerts as permissive for select to authenticated
  using ((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)));

create policy "clinic_rw" on public.stock_items as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "clinic_rw" on public.stock_movements as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "clinic_rw" on public.treatment_items as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "patient_read" on public.treatment_items as permissive for select to authenticated
  using ((plan_id IN ( SELECT treatment_plans.id
   FROM treatment_plans
  WHERE (treatment_plans.patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)))));

create policy "clinic_rw" on public.treatment_plans as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "patient_read" on public.treatment_plans as permissive for select to authenticated
  using ((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)));

create policy "clinic_rw" on public.vitals as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids)));

create policy "patient_read" on public.vitals as permissive for select to authenticated
  using ((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)));

create policy "clinical_rw" on public.weight_checkins as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids)));

create policy "patient_insert" on public.weight_checkins as permissive for insert to authenticated
  with check (((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)) AND (clinic_id IN ( SELECT my_patient_clinic_ids() AS my_patient_clinic_ids)) AND (reviewed_at IS NULL) AND (notified_at IS NULL) AND (drive_url IS NULL)));

create policy "patient_read" on public.weight_checkins as permissive for select to authenticated
  using ((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)));

create policy "clinic_rw" on public.weight_logs as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "patient_insert" on public.weight_logs as permissive for insert to authenticated
  with check (((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)) AND (clinic_id IN ( SELECT my_patient_clinic_ids() AS my_patient_clinic_ids)) AND registrado_pelo_paciente));

create policy "patient_read" on public.weight_logs as permissive for select to authenticated
  using ((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)));

create policy "clinic_rw" on public.weight_treatments as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "patient_read" on public.weight_treatments as permissive for select to authenticated
  using ((patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)));

create policy "clinic_rw" on public.work_events as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "clinic_rw" on public.work_places as permissive for all to authenticated
  using ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)))
  with check ((clinic_id IN ( SELECT my_clinic_ids() AS my_clinic_ids)));

create policy "pepmh_signed_clinic_rw" on storage.objects as permissive for all to authenticated
  using (((bucket_id = 'signed-docs'::text) AND (((storage.foldername(name))[1])::uuid IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids))))
  with check (((bucket_id = 'signed-docs'::text) AND (((storage.foldername(name))[1])::uuid IN ( SELECT my_clinical_clinic_ids() AS my_clinical_clinic_ids))));

create policy "pepmh_signed_patient_read" on storage.objects as permissive for select to authenticated
  using (((bucket_id = 'signed-docs'::text) AND (EXISTS ( SELECT 1
   FROM documents d
  WHERE ((d.signed_file_path = objects.name) AND (d.patient_id IN ( SELECT my_patient_ids() AS my_patient_ids)))))));

create policy "progress_clinic_read" on storage.objects as permissive for select to authenticated
  using (((bucket_id = 'progress-photos'::text) AND ((storage.foldername(name))[1] IN ( SELECT (x.x)::text AS x
   FROM my_clinical_clinic_ids() x(x)))));

create policy "progress_patient_insert" on storage.objects as permissive for insert to authenticated
  with check (((bucket_id = 'progress-photos'::text) AND ((storage.foldername(name))[2] IN ( SELECT (x.x)::text AS x
   FROM my_patient_ids() x(x))) AND ((storage.foldername(name))[1] IN ( SELECT (x.x)::text AS x
   FROM my_patient_clinic_ids() x(x)))));

create policy "progress_patient_read" on storage.objects as permissive for select to authenticated
  using (((bucket_id = 'progress-photos'::text) AND ((storage.foldername(name))[2] IN ( SELECT (x.x)::text AS x
   FROM my_patient_ids() x(x)))));
