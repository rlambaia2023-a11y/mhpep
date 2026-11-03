-- Migração 20261103071649 · work_places_events_checkins_google
-- Locais de atendimento do profissional (hospitais, clínicas, consultórios)
create table public.work_places (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  professional_id uuid not null,
  name text not null check (length(trim(name)) > 1),
  kind text not null default 'hospital' check (kind in ('hospital','clinica','consultorio','maternidade','outro')),
  address text, city text, phone text, color text default '#7c3aed', notes text,
  travel_min int not null default 30 check (travel_min between 0 and 240),
  active boolean not null default true,
  created_at timestamptz not null default now()
);
create index on public.work_places(clinic_id, professional_id);

-- Compromissos fora da agenda de pacientes (plantões, atendimentos em outros locais) e eventos vindos do Google
create table public.work_events (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  professional_id uuid not null,
  place_id uuid references public.work_places(id) on delete set null,
  title text not null,
  kind text not null default 'atendimento' check (kind in ('plantao','atendimento','cirurgia','parto','reuniao','pessoal','outro','google')),
  starts_at timestamptz not null, ends_at timestamptz not null,
  location text, notes text,
  source text not null default 'pepmh' check (source in ('pepmh','google')),
  google_event_id text, series_id uuid,
  created_at timestamptz not null default now(),
  check (ends_at > starts_at)
);
create index on public.work_events(clinic_id, professional_id, starts_at);
create unique index work_events_google_uq on public.work_events(clinic_id, google_event_id) where source = 'google';

alter table public.appointments add column if not exists google_event_id text;

alter table public.work_places enable row level security;
alter table public.work_events enable row level security;
create policy clinic_rw on public.work_places for all to authenticated using (clinic_id in (select public.my_clinic_ids())) with check (clinic_id in (select public.my_clinic_ids()));
create policy clinic_rw on public.work_events for all to authenticated using (clinic_id in (select public.my_clinic_ids())) with check (clinic_id in (select public.my_clinic_ids()));

-- Integração com a conta Google da clínica (Apps Script). Só o responsável vê/edita.
create table public.clinic_integrations (
  clinic_id uuid primary key references public.clinics(id) on delete cascade,
  gas_url text check (gas_url is null or gas_url ~ '^https://script\.google\.com/macros/s/[A-Za-z0-9_-]+/exec$'),
  gas_secret text,
  notify_email text,
  calendar_sync boolean not null default true,
  last_sync_at timestamptz, last_error text,
  updated_at timestamptz not null default now()
);
alter table public.clinic_integrations enable row level security;
create policy owner_rw on public.clinic_integrations for all to authenticated
  using (exists (select 1 from public.clinic_members m where m.clinic_id = clinic_integrations.clinic_id and m.user_id = auth.uid() and m.role = 'owner'))
  with check (exists (select 1 from public.clinic_members m where m.clinic_id = clinic_integrations.clinic_id and m.user_id = auth.uid() and m.role = 'owner'));

-- Acompanhamento semanal enviado pelo paciente
create table public.weight_checkins (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  data date not null default current_date,
  semana date generated always as ((date_trunc('week', data::timestamp))::date) stored,
  dose text, peso numeric(5,1) check (peso is null or peso between 20 and 400),
  queixas text, sintomas text[] not null default '{}',
  photo_path text, drive_url text,
  notified_at timestamptz, notify_error text,
  reviewed_at timestamptz, reviewed_by uuid, resposta text,
  created_at timestamptz not null default now(),
  unique (patient_id, semana)
);
create index on public.weight_checkins(clinic_id, created_at desc);
alter table public.weight_checkins enable row level security;
create policy clinical_rw on public.weight_checkins for all to authenticated using (clinic_id in (select public.my_clinical_clinic_ids())) with check (clinic_id in (select public.my_clinical_clinic_ids()));
create policy patient_read on public.weight_checkins for select to authenticated using (patient_id in (select public.my_patient_ids()));
create policy patient_insert on public.weight_checkins for insert to authenticated with check (patient_id in (select public.my_patient_ids()) and clinic_id in (select public.my_patient_clinic_ids()) and reviewed_at is null and notified_at is null and drive_url is null);

create or replace function public.checkin_limits() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.data > current_date then raise exception 'A data não pode ser no futuro.' using errcode = 'P0001'; end if;
  if (select count(*) from public.weight_checkins c where c.patient_id = new.patient_id and c.id <> new.id
      and date_trunc('month', c.data) = date_trunc('month', new.data)) >= 4 then
    raise exception 'Você já enviou os 4 acompanhamentos deste mês.' using errcode = 'P0001';
  end if;
  if new.photo_path is not null and split_part(new.photo_path, '/', 2) <> new.patient_id::text then
    raise exception 'Foto inválida.' using errcode = 'P0001';
  end if;
  return new;
end $$;
create trigger checkin_limits before insert on public.weight_checkins for each row execute function public.checkin_limits();

-- Fotos de evolução: bucket privado. Caminho: <clinic_id>/<patient_id>/<arquivo>
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('progress-photos', 'progress-photos', false, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;
create policy progress_patient_insert on storage.objects for insert to authenticated with check (
  bucket_id = 'progress-photos' and (storage.foldername(name))[2]::uuid in (select public.my_patient_ids()) and (storage.foldername(name))[1]::uuid in (select public.my_patient_clinic_ids()));
create policy progress_patient_read on storage.objects for select to authenticated using (
  bucket_id = 'progress-photos' and (storage.foldername(name))[2]::uuid in (select public.my_patient_ids()));
create policy progress_clinic_read on storage.objects for select to authenticated using (
  bucket_id = 'progress-photos' and (storage.foldername(name))[1]::uuid in (select public.my_clinical_clinic_ids()));

-- Agendamento online passa a respeitar compromissos externos e eventos do Google (com tempo de deslocamento)
create or replace function public.public_slots(p_slug text, p_professional uuid, p_from date, p_days integer default 14)
 returns table(starts_at timestamptz, modality text)
 language plpgsql stable security definer set search_path to 'public'
as $function$
declare c public.clinics; m public.clinic_members; d date; a record; t timestamptz; tend timestamptz; step interval; online_ok boolean; busy_on boolean; busy_pre boolean;
begin
  select * into c from public.clinics where slug = lower(trim(p_slug)) and public_booking;
  if not found then return; end if;
  select * into m from public.clinic_members where clinic_id = c.id and user_id = p_professional and role in ('owner','dentista');
  if not found then return; end if;
  step := make_interval(mins => m.slot_min);
  online_ok := m.accepts_online and (m.meet_url is not null or c.booking_requires_approval);
  for d in select generate_series(greatest(p_from, (now() at time zone 'America/Sao_Paulo')::date), least(p_from + least(greatest(p_days,1),31) - 1, (now() at time zone 'America/Sao_Paulo')::date + 60), interval '1 day')::date loop
    for a in select * from public.availability v where v.clinic_id = c.id and v.professional_id = m.user_id and v.weekday = extract(dow from d)::int order by v.start_time loop
      t := (d + a.start_time) at time zone 'America/Sao_Paulo';
      tend := (d + a.end_time) at time zone 'America/Sao_Paulo';
      while t + step <= tend loop
        if t >= now() + make_interval(hours => c.min_lead_hours)
           and not exists (select 1 from public.appointments x where x.professional_id = m.user_id and x.status not in ('cancelado','faltou') and coalesce(x.approval,'') <> 'recusado' and x.starts_at < t + step and x.ends_at > t) then
          -- online: só não pode sobrepor; presencial: precisa de tempo para chegar/sair do outro local
          busy_on := exists (select 1 from public.work_events w where w.professional_id = m.user_id and w.clinic_id = c.id and w.starts_at < t + step and w.ends_at > t);
          busy_pre := exists (select 1 from public.work_events w left join public.work_places pl on pl.id = w.place_id
                       where w.professional_id = m.user_id and w.clinic_id = c.id
                         and w.starts_at < t + step + make_interval(mins => coalesce(pl.travel_min, 30))
                         and w.ends_at > t - make_interval(mins => coalesce(pl.travel_min, 30)));
          if a.modality in ('ambos','online') and online_ok and not busy_on then starts_at := t; modality := 'online'; return next; end if;
          if a.modality in ('ambos','presencial') and m.accepts_presencial and not busy_pre then starts_at := t; modality := 'presencial'; return next; end if;
        end if;
        t := t + step;
      end loop;
    end loop;
  end loop;
end $function$;
;
