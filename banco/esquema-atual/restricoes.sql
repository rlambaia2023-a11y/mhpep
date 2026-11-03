-- clinics: clinics_pkey
PRIMARY KEY (id);
-- clinic_members: clinic_members_role_check
CHECK ((role = ANY (ARRAY['owner'::text, 'dentista'::text, 'secretaria'::text])));
-- clinic_members: clinic_members_pkey
PRIMARY KEY (clinic_id, user_id);
-- clinic_members: clinic_members_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- clinic_members: clinic_members_user_id_fkey
FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
-- insurances: insurances_pkey
PRIMARY KEY (id);
-- insurances: insurances_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- appointments: appointments_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- patients: patients_name_check
CHECK ((length(TRIM(BOTH FROM name)) > 1));
-- patients: patients_sex_check
CHECK ((sex = ANY (ARRAY['F'::text, 'M'::text, 'O'::text])));
-- patients: patients_pkey
PRIMARY KEY (id);
-- patients: patients_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- patients: patients_insurance_id_fkey
FOREIGN KEY (insurance_id) REFERENCES insurances(id) ON DELETE SET NULL;
-- procedures: procedures_duration_min_check
CHECK ((duration_min > 0));
-- procedures: procedures_material_cost_check
CHECK ((material_cost >= (0)::numeric));
-- procedures: procedures_hour_cost_check
CHECK ((hour_cost >= (0)::numeric));
-- procedures: procedures_price_check
CHECK ((price >= (0)::numeric));
-- procedures: procedures_pkey
PRIMARY KEY (id);
-- procedures: procedures_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- appointments: appointments_status_check
CHECK ((status = ANY (ARRAY['agendado'::text, 'confirmado'::text, 'em_atendimento'::text, 'atendido'::text, 'faltou'::text, 'cancelado'::text])));
-- appointments: appointments_check
CHECK ((ends_at > starts_at));
-- appointments: appointments_pkey
PRIMARY KEY (id);
-- appointments: appointments_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE;
-- appointments: appointments_professional_id_fkey
FOREIGN KEY (professional_id) REFERENCES auth.users(id) ON DELETE SET NULL;
-- anamneses: anamneses_pkey
PRIMARY KEY (id);
-- anamneses: anamneses_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- anamneses: anamneses_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE;
-- anamneses: anamneses_created_by_fkey
FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
-- evolutions: evolutions_pkey
PRIMARY KEY (id);
-- evolutions: evolutions_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- evolutions: evolutions_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE;
-- evolutions: evolutions_professional_id_fkey
FOREIGN KEY (professional_id) REFERENCES auth.users(id) ON DELETE SET NULL;
-- odontogram: odontogram_tooth_check
CHECK (((tooth >= 11) AND (tooth <= 85)));
-- odontogram: odontogram_status_check
CHECK ((status = ANY (ARRAY['existente'::text, 'a_realizar'::text, 'realizado'::text])));
-- odontogram: odontogram_pkey
PRIMARY KEY (id);
-- odontogram: odontogram_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- odontogram: odontogram_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE;
-- treatment_plans: treatment_plans_status_check
CHECK ((status = ANY (ARRAY['orcamento'::text, 'aprovado'::text, 'em_andamento'::text, 'concluido'::text, 'recusado'::text])));
-- treatment_plans: treatment_plans_pkey
PRIMARY KEY (id);
-- treatment_plans: treatment_plans_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- treatment_plans: treatment_plans_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE;
-- availability: availability_check
CHECK ((end_time > start_time));
-- availability: availability_pkey
PRIMARY KEY (id);
-- treatment_items: treatment_items_status_check
CHECK ((status = ANY (ARRAY['pendente'::text, 'realizado'::text])));
-- treatment_items: treatment_items_pkey
PRIMARY KEY (id);
-- treatment_items: treatment_items_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- treatment_items: treatment_items_plan_id_fkey
FOREIGN KEY (plan_id) REFERENCES treatment_plans(id) ON DELETE CASCADE;
-- treatment_items: treatment_items_procedure_id_fkey
FOREIGN KEY (procedure_id) REFERENCES procedures(id) ON DELETE SET NULL;
-- documents: documents_doc_type_check
CHECK ((doc_type = ANY (ARRAY['receituario'::text, 'atestado'::text, 'declaracao'::text, 'carta'::text, 'exames'::text, 'cirurgia'::text, 'laudo'::text, 'orcamento'::text])));
-- documents: documents_pkey
PRIMARY KEY (id);
-- documents: documents_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- documents: documents_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE;
-- documents: documents_professional_id_fkey
FOREIGN KEY (professional_id) REFERENCES auth.users(id) ON DELETE SET NULL;
-- document_templates: document_templates_pkey
PRIMARY KEY (id);
-- document_templates: document_templates_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- finance_entries: finance_entries_kind_check
CHECK ((kind = ANY (ARRAY['receita'::text, 'despesa'::text])));
-- finance_entries: finance_entries_amount_check
CHECK ((amount > (0)::numeric));
-- finance_entries: finance_entries_pkey
PRIMARY KEY (id);
-- finance_entries: finance_entries_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- finance_entries: finance_entries_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE SET NULL;
-- finance_entries: finance_entries_plan_id_fkey
FOREIGN KEY (plan_id) REFERENCES treatment_plans(id) ON DELETE SET NULL;
-- stock_items: stock_items_pkey
PRIMARY KEY (id);
-- stock_items: stock_items_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- stock_movements: stock_movements_kind_check
CHECK ((kind = ANY (ARRAY['entrada'::text, 'saida'::text, 'ajuste'::text])));
-- stock_movements: stock_movements_quantity_check
CHECK ((quantity > (0)::numeric));
-- stock_movements: stock_movements_pkey
PRIMARY KEY (id);
-- stock_movements: stock_movements_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- stock_movements: stock_movements_item_id_fkey
FOREIGN KEY (item_id) REFERENCES stock_items(id) ON DELETE CASCADE;
-- stock_movements: stock_movements_created_by_fkey
FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
-- crm_leads: crm_leads_stage_check
CHECK ((stage = ANY (ARRAY['novo'::text, 'contato'::text, 'avaliacao'::text, 'orcamento'::text, 'fechado'::text, 'perdido'::text])));
-- crm_leads: crm_leads_pkey
PRIMARY KEY (id);
-- crm_leads: crm_leads_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- crm_leads: crm_leads_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE SET NULL;
-- campaigns: campaigns_pkey
PRIMARY KEY (id);
-- campaigns: campaigns_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- return_alerts: return_alerts_pkey
PRIMARY KEY (id);
-- return_alerts: return_alerts_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- return_alerts: return_alerts_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE;
-- ideas: ideas_pkey
PRIMARY KEY (id);
-- ideas: ideas_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- clinic_members: clinic_members_profession_check
CHECK ((profession = ANY (ARRAY['odontologia'::text, 'medicina'::text, 'outra'::text])));
-- availability: availability_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- availability: availability_professional_id_fkey
FOREIGN KEY (professional_id) REFERENCES auth.users(id) ON DELETE CASCADE;
-- clinic_invites: clinic_invites_role_check
CHECK ((role = ANY (ARRAY['dentista'::text, 'secretaria'::text])));
-- clinic_invites: clinic_invites_profession_check
CHECK ((profession = ANY (ARRAY['odontologia'::text, 'medicina'::text, 'outra'::text])));
-- clinic_invites: clinic_invites_pkey
PRIMARY KEY (id);
-- clinic_invites: clinic_invites_code_key
UNIQUE (code);
-- clinic_invites: clinic_invites_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- clinic_invites: clinic_invites_created_by_fkey
FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
-- clinic_invites: clinic_invites_used_by_fkey
FOREIGN KEY (used_by) REFERENCES auth.users(id) ON DELETE SET NULL;
-- patients: patients_user_id_key
UNIQUE (user_id);
-- patients: patients_user_id_fkey
FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
-- patients: patients_portal_code_key
UNIQUE (portal_code);
-- vitals: vitals_pa_sis_check
CHECK (((pa_sis >= 40) AND (pa_sis <= 300)));
-- vitals: vitals_pa_dia_check
CHECK (((pa_dia >= 20) AND (pa_dia <= 200)));
-- vitals: vitals_fc_check
CHECK (((fc >= 20) AND (fc <= 250)));
-- vitals: vitals_fr_check
CHECK (((fr >= 4) AND (fr <= 80)));
-- weight_treatments: weight_treatments_patient_id_key
UNIQUE (patient_id);
-- weight_treatments: weight_treatments_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- vitals: vitals_temp_check
CHECK (((temp >= (30)::numeric) AND (temp <= (45)::numeric)));
-- vitals: vitals_spo2_check
CHECK (((spo2 >= 50) AND (spo2 <= 100)));
-- vitals: vitals_peso_check
CHECK (((peso >= 0.5) AND (peso <= (400)::numeric)));
-- vitals: vitals_altura_check
CHECK (((altura >= 0.3) AND (altura <= 2.5)));
-- vitals: vitals_glicemia_check
CHECK (((glicemia >= 10) AND (glicemia <= 1000)));
-- vitals: vitals_pkey
PRIMARY KEY (id);
-- vitals: vitals_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- vitals: vitals_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE;
-- vitals: vitals_created_by_fkey
FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
-- appointment_requests: appointment_requests_period_check
CHECK ((period = ANY (ARRAY['manha'::text, 'tarde'::text, 'noite'::text, 'qualquer'::text])));
-- weight_treatments: weight_treatments_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE;
-- appointment_requests: appointment_requests_status_check
CHECK ((status = ANY (ARRAY['pendente'::text, 'agendado'::text, 'recusado'::text, 'cancelado'::text])));
-- appointment_requests: appointment_requests_pkey
PRIMARY KEY (id);
-- appointment_requests: appointment_requests_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- appointment_requests: appointment_requests_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE;
-- appointment_requests: appointment_requests_professional_id_fkey
FOREIGN KEY (professional_id) REFERENCES auth.users(id) ON DELETE SET NULL;
-- clinics: clinics_slug_key
UNIQUE (slug);
-- clinics: clinics_slug_check
CHECK ((slug ~ '^[a-z0-9][a-z0-9-]{2,40}$'::text));
-- clinics: clinics_min_lead_hours_check
CHECK (((min_lead_hours >= 0) AND (min_lead_hours <= 168)));
-- clinic_members: clinic_members_meet_url_check
CHECK (((meet_url IS NULL) OR (meet_url ~ '^https://'::text)));
-- clinic_members: clinic_members_slot_min_check
CHECK (((slot_min >= 10) AND (slot_min <= 240)));
-- availability: availability_weekday_check
CHECK (((weekday >= 0) AND (weekday <= 6)));
-- availability: availability_modality_check
CHECK ((modality = ANY (ARRAY['ambos'::text, 'online'::text, 'presencial'::text])));
-- appointments: appointments_modality_check
CHECK ((modality = ANY (ARRAY['presencial'::text, 'online'::text])));
-- appointments: appointments_meeting_url_check
CHECK (((meeting_url IS NULL) OR (meeting_url ~ '^https://'::text)));
-- documents: documents_verify_code_key
UNIQUE (verify_code);
-- documents: documents_signed_by_fkey
FOREIGN KEY (signed_by) REFERENCES auth.users(id) ON DELETE SET NULL;
-- appointment_requests: appointment_requests_modality_check
CHECK ((modality = ANY (ARRAY['presencial'::text, 'online'::text])));
-- clinics: clinics_logo_url_check
CHECK (((logo_url IS NULL) OR ((logo_url ~ '^data:image/(svg\+xml|png|jpeg|webp);base64,'::text) AND (length(logo_url) < 400000))));
-- appointments: appointments_approval_check
CHECK ((approval = ANY (ARRAY['pendente'::text, 'aprovado'::text, 'recusado'::text])));
-- documents: documents_share_token_key
UNIQUE (share_token);
-- clinic_integrations: clinic_integrations_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- documents: documents_share_token_check
CHECK (((share_token IS NULL) OR (length(share_token) >= 24)));
-- import_keys: import_keys_pkey
PRIMARY KEY (key_hash);
-- import_staging: import_staging_pkey
PRIMARY KEY (id);
-- weight_treatments: weight_treatments_frequencia_dias_check
CHECK (((frequencia_dias >= 1) AND (frequencia_dias <= 60)));
-- weight_treatments: weight_treatments_peso_inicial_check
CHECK (((peso_inicial >= (20)::numeric) AND (peso_inicial <= (400)::numeric)));
-- weight_treatments: weight_treatments_peso_meta_check
CHECK (((peso_meta >= (20)::numeric) AND (peso_meta <= (400)::numeric)));
-- weight_treatments: weight_treatments_altura_check
CHECK (((altura >= 0.5) AND (altura <= 2.5)));
-- weight_treatments: weight_treatments_valor_mensalidade_check
CHECK ((valor_mensalidade >= (0)::numeric));
-- weight_treatments: weight_treatments_status_pagamento_check
CHECK ((status_pagamento = ANY (ARRAY['pago'::text, 'pendente'::text, 'atrasado'::text])));
-- weight_treatments: weight_treatments_pkey
PRIMARY KEY (id);
-- weight_logs: weight_logs_peso_check
CHECK (((peso >= (20)::numeric) AND (peso <= (400)::numeric)));
-- weight_logs: weight_logs_cintura_cm_check
CHECK (((cintura_cm >= (30)::numeric) AND (cintura_cm <= (250)::numeric)));
-- weight_logs: weight_logs_quadril_cm_check
CHECK (((quadril_cm >= (30)::numeric) AND (quadril_cm <= (250)::numeric)));
-- weight_logs: weight_logs_gordura_pct_check
CHECK (((gordura_pct >= (2)::numeric) AND (gordura_pct <= (75)::numeric)));
-- weight_logs: weight_logs_pkey
PRIMARY KEY (id);
-- weight_logs: weight_logs_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- weight_logs: weight_logs_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE;
-- dose_logs: dose_logs_pkey
PRIMARY KEY (id);
-- dose_logs: dose_logs_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- dose_logs: dose_logs_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE;
-- dose_logs: dose_logs_aplicado_por_fkey
FOREIGN KEY (aplicado_por) REFERENCES auth.users(id) ON DELETE SET NULL;
-- work_places: work_places_name_check
CHECK ((length(TRIM(BOTH FROM name)) > 1));
-- work_places: work_places_kind_check
CHECK ((kind = ANY (ARRAY['hospital'::text, 'clinica'::text, 'consultorio'::text, 'maternidade'::text, 'outro'::text])));
-- work_places: work_places_travel_min_check
CHECK (((travel_min >= 0) AND (travel_min <= 240)));
-- work_places: work_places_pkey
PRIMARY KEY (id);
-- work_places: work_places_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- work_events: work_events_kind_check
CHECK ((kind = ANY (ARRAY['plantao'::text, 'atendimento'::text, 'cirurgia'::text, 'parto'::text, 'reuniao'::text, 'pessoal'::text, 'outro'::text, 'google'::text])));
-- work_events: work_events_source_check
CHECK ((source = ANY (ARRAY['pepmh'::text, 'google'::text])));
-- work_events: work_events_check
CHECK ((ends_at > starts_at));
-- work_events: work_events_pkey
PRIMARY KEY (id);
-- work_events: work_events_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- work_events: work_events_place_id_fkey
FOREIGN KEY (place_id) REFERENCES work_places(id) ON DELETE SET NULL;
-- clinic_integrations: clinic_integrations_gas_url_check
CHECK (((gas_url IS NULL) OR (gas_url ~ '^https://script\.google\.com/macros/s/[A-Za-z0-9_-]+/exec$'::text)));
-- clinic_integrations: clinic_integrations_pkey
PRIMARY KEY (clinic_id);
-- weight_checkins: weight_checkins_peso_check
CHECK (((peso IS NULL) OR ((peso >= (20)::numeric) AND (peso <= (400)::numeric))));
-- weight_checkins: weight_checkins_pkey
PRIMARY KEY (id);
-- weight_checkins: weight_checkins_patient_id_semana_key
UNIQUE (patient_id, semana);
-- weight_checkins: weight_checkins_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
-- weight_checkins: weight_checkins_patient_id_fkey
FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE CASCADE;
-- clinics: clinics_theme_primary_check
CHECK ((theme_primary ~ '^#[0-9a-fA-F]{6}$'::text));
-- clinics: clinics_theme_accent_check
CHECK ((theme_accent ~ '^#[0-9a-fA-F]{6}$'::text));
-- google_jobs: google_jobs_kind_check
CHECK ((kind = ANY (ARRAY['upsertEvent'::text, 'deleteEvent'::text, 'checkin'::text, 'test'::text])));
-- google_jobs: google_jobs_ref_table_check
CHECK ((ref_table = ANY (ARRAY['appointments'::text, 'work_events'::text, 'weight_checkins'::text])));
-- google_jobs: google_jobs_status_check
CHECK ((status = ANY (ARRAY['pendente'::text, 'enviado'::text, 'ok'::text, 'erro'::text])));
-- google_jobs: google_jobs_pkey
PRIMARY KEY (id);
-- google_jobs: google_jobs_clinic_id_fkey
FOREIGN KEY (clinic_id) REFERENCES clinics(id) ON DELETE CASCADE;
