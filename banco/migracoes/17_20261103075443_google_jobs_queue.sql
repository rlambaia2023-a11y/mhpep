-- Migração 20261103075443 · google_jobs_queue
create table public.google_jobs (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  kind text not null check (kind in ('upsertEvent','deleteEvent','checkin','test')),
  payload jsonb not null default '{}',
  ref_table text check (ref_table in ('appointments','work_events','weight_checkins')),
  ref_id uuid,
  status text not null default 'pendente' check (status in ('pendente','enviado','ok','erro')),
  attempts int not null default 0,
  result jsonb, error text,
  created_at timestamptz not null default now(), sent_at timestamptz, done_at timestamptz
);
create index on public.google_jobs(clinic_id, status, created_at);
alter table public.google_jobs enable row level security; -- só o servidor (service role) acessa
alter table public.clinic_integrations add column if not exists last_seen_at timestamptz, add column if not exists account_email text;
create unique index if not exists clinic_integrations_secret_uq on public.clinic_integrations(gas_secret);
update public.clinic_integrations set gas_url = null;
;
