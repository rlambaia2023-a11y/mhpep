-- Migração 20261103070259 · weight_program
create table public.weight_treatments (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  medication text not null default 'Tirzepatida',
  dose_inicial text, dose_atual text,
  frequencia_dias int not null default 7 check (frequencia_dias between 1 and 60),
  data_inicio date, proxima_aplicacao date,
  peso_inicial numeric(5,1) check (peso_inicial between 20 and 400),
  peso_meta numeric(5,1) check (peso_meta between 20 and 400),
  altura numeric(4,2) check (altura between 0.5 and 2.5),
  valor_mensalidade numeric(12,2) check (valor_mensalidade >= 0),
  data_vencimento date,
  status_pagamento text not null default 'pendente' check (status_pagamento in ('pago','pendente','atrasado')),
  ativo boolean not null default true,
  lembrete_ativo boolean not null default true,
  observacoes text,
  source text, source_id text,
  created_at timestamptz not null default now(),
  unique (patient_id)
);
create index on public.weight_treatments(clinic_id, proxima_aplicacao);

create table public.weight_logs (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  data date not null default current_date,
  peso numeric(5,1) not null check (peso between 20 and 400),
  cintura_cm numeric(5,1) check (cintura_cm between 30 and 250),
  quadril_cm numeric(5,1) check (quadril_cm between 30 and 250),
  gordura_pct numeric(4,1) check (gordura_pct between 2 and 75),
  observacao text,
  registrado_pelo_paciente boolean not null default false,
  source text,
  created_at timestamptz not null default now()
);
create index on public.weight_logs(patient_id, data);

create table public.dose_logs (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  data_aplicacao date not null default current_date,
  dose text not null,
  local_aplicacao text,
  observacao text,
  aplicado_por uuid references auth.users(id) on delete set null,
  source text,
  created_at timestamptz not null default now()
);
create index on public.dose_logs(patient_id, data_aplicacao desc);

alter table public.weight_treatments enable row level security;
alter table public.weight_logs enable row level security;
alter table public.dose_logs enable row level security;
-- equipe da clínica (incl. recepção, que cuida de mensalidade e lembretes)
create policy "clinic_rw" on public.weight_treatments for all to authenticated using (clinic_id in (select public.my_clinic_ids())) with check (clinic_id in (select public.my_clinic_ids()));
create policy "clinic_rw" on public.weight_logs for all to authenticated using (clinic_id in (select public.my_clinic_ids())) with check (clinic_id in (select public.my_clinic_ids()));
create policy "clinic_rw" on public.dose_logs for all to authenticated using (clinic_id in (select public.my_clinic_ids())) with check (clinic_id in (select public.my_clinic_ids()));
-- paciente vê o próprio tratamento e registra o próprio peso
create policy "patient_read" on public.weight_treatments for select to authenticated using (patient_id in (select public.my_patient_ids()));
create policy "patient_read" on public.weight_logs for select to authenticated using (patient_id in (select public.my_patient_ids()));
create policy "patient_insert" on public.weight_logs for insert to authenticated with check (patient_id in (select public.my_patient_ids()) and clinic_id in (select public.my_patient_clinic_ids()) and registrado_pelo_paciente);
create policy "patient_read" on public.dose_logs for select to authenticated using (patient_id in (select public.my_patient_ids()));
;
