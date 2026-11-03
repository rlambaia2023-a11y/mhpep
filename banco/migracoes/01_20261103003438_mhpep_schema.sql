-- Migração 20261103003438 · pepmh_schema
create extension if not exists pgcrypto;

create table public.clinics (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  cnpj text, phone text, email text, address text, city text, state text,
  rx_header text, rx_footer text,
  created_at timestamptz not null default now()
);

create table public.clinic_members (
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'owner' check (role in ('owner','dentista','secretaria')),
  full_name text not null default '',
  council text default 'CRO', council_number text, council_uf text, specialty text, cpf text,
  color text default '#0f766e',
  created_at timestamptz not null default now(),
  primary key (clinic_id, user_id)
);
create index on public.clinic_members(user_id);

create or replace function public.my_clinic_ids() returns setof uuid
language sql stable security definer set search_path = public as $$
  select clinic_id from public.clinic_members where user_id = auth.uid()
$$;
revoke all on function public.my_clinic_ids() from public, anon;
grant execute on function public.my_clinic_ids() to authenticated;

create table public.insurances (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  name text not null, ans_code text, phone text, notes text, discount_pct numeric(5,2) default 0,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.patients (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  record_number serial,
  name text not null check (length(trim(name)) > 1),
  cpf text, rg text, birth_date date,
  sex text check (sex in ('F','M','O')),
  phone text, email text,
  zip text, address text, city text, state text,
  insurance_id uuid references public.insurances(id) on delete set null,
  insurance_card text,
  guardian_name text, occupation text, origin text,
  tags text[] not null default '{}',
  alerts text,
  notes text,
  active boolean not null default true,
  created_at timestamptz not null default now()
);
create index on public.patients(clinic_id, name);

create table public.procedures (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  name text not null, category text, code text,
  duration_min int not null default 30 check (duration_min > 0),
  material_cost numeric(12,2) not null default 0 check (material_cost >= 0),
  hour_cost numeric(12,2) not null default 0 check (hour_cost >= 0),
  tax_pct numeric(5,2) not null default 0, margin_pct numeric(5,2) not null default 30,
  price numeric(12,2) not null default 0 check (price >= 0),
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.appointments (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  patient_id uuid references public.patients(id) on delete cascade,
  professional_id uuid references auth.users(id) on delete set null,
  title text,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  status text not null default 'agendado' check (status in ('agendado','confirmado','em_atendimento','atendido','faltou','cancelado')),
  kind text default 'consulta',
  notes text,
  created_at timestamptz not null default now(),
  check (ends_at > starts_at)
);
create index on public.appointments(clinic_id, starts_at);

create table public.anamneses (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  data jsonb not null default '{}',
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create table public.evolutions (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  professional_id uuid references auth.users(id) on delete set null,
  professional_name text,
  chief_complaint text,
  content text not null,
  created_at timestamptz not null default now()
);
create index on public.evolutions(patient_id, created_at desc);

create table public.odontogram (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  tooth int not null check (tooth between 11 and 85),
  faces text[] not null default '{}',
  condition text not null,
  status text not null default 'existente' check (status in ('existente','a_realizar','realizado')),
  notes text,
  created_at timestamptz not null default now()
);
create index on public.odontogram(patient_id);

create table public.treatment_plans (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  title text not null default 'Plano de tratamento',
  status text not null default 'orcamento' check (status in ('orcamento','aprovado','em_andamento','concluido','recusado')),
  discount numeric(12,2) not null default 0,
  payment_terms text,
  created_at timestamptz not null default now()
);

create table public.treatment_items (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  plan_id uuid not null references public.treatment_plans(id) on delete cascade,
  procedure_id uuid references public.procedures(id) on delete set null,
  description text not null,
  tooth int, faces text[] default '{}',
  price numeric(12,2) not null default 0,
  status text not null default 'pendente' check (status in ('pendente','realizado')),
  done_at timestamptz,
  created_at timestamptz not null default now()
);
create index on public.treatment_items(plan_id);

create table public.documents (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  professional_id uuid references auth.users(id) on delete set null,
  professional_name text,
  doc_type text not null check (doc_type in ('receituario','atestado','declaracao','carta','exames','cirurgia','laudo','orcamento')),
  rx_type text,
  content text not null,
  no_date boolean not null default false,
  sent_to text,
  created_at timestamptz not null default now()
);
create index on public.documents(patient_id, created_at desc);

create table public.document_templates (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  doc_type text not null,
  title text not null,
  content text not null,
  created_at timestamptz not null default now()
);

create table public.finance_entries (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  kind text not null check (kind in ('receita','despesa')),
  description text not null,
  category text,
  amount numeric(12,2) not null check (amount > 0),
  due_date date not null default current_date,
  paid_at date,
  method text,
  patient_id uuid references public.patients(id) on delete set null,
  plan_id uuid references public.treatment_plans(id) on delete set null,
  created_at timestamptz not null default now()
);
create index on public.finance_entries(clinic_id, due_date);

create table public.stock_items (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  name text not null, category text, unit text not null default 'un',
  quantity numeric(12,2) not null default 0,
  min_quantity numeric(12,2) not null default 0,
  unit_cost numeric(12,2) not null default 0,
  supplier text, expires_at date,
  created_at timestamptz not null default now()
);

create table public.stock_movements (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  item_id uuid not null references public.stock_items(id) on delete cascade,
  kind text not null check (kind in ('entrada','saida','ajuste')),
  quantity numeric(12,2) not null check (quantity > 0),
  note text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create or replace function public.apply_stock_movement() returns trigger
language plpgsql set search_path = public as $$
begin
  update public.stock_items
     set quantity = case new.kind when 'entrada' then quantity + new.quantity
                                  when 'saida' then quantity - new.quantity
                                  else new.quantity end
   where id = new.item_id and clinic_id = new.clinic_id;
  return new;
end $$;
create trigger trg_stock_movement after insert on public.stock_movements
for each row execute function public.apply_stock_movement();

create table public.crm_leads (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  name text not null, phone text, email text, source text,
  stage text not null default 'novo' check (stage in ('novo','contato','avaliacao','orcamento','fechado','perdido')),
  interest text, value numeric(12,2) default 0, notes text,
  patient_id uuid references public.patients(id) on delete set null,
  created_at timestamptz not null default now()
);

create table public.campaigns (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  title text not null, audience text not null default 'todos', message text not null,
  created_at timestamptz not null default now()
);

create table public.return_alerts (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  due_date date not null, reason text,
  done boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.ideas (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.clinics(id) on delete cascade,
  author_name text, text text not null, votes int not null default 0,
  status text not null default 'nova',
  created_at timestamptz not null default now()
);

-- RLS
do $$
declare t text;
begin
  foreach t in array array['insurances','patients','procedures','appointments','anamneses','evolutions','odontogram','treatment_plans','treatment_items','documents','document_templates','finance_entries','stock_items','stock_movements','crm_leads','campaigns','return_alerts','ideas']
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy "clinic_rw" on public.%I for all to authenticated using (clinic_id in (select public.my_clinic_ids())) with check (clinic_id in (select public.my_clinic_ids()))', t);
    execute format('create index if not exists %I on public.%I(clinic_id)', t || '_clinic_idx', t);
  end loop;
end $$;

alter table public.clinics enable row level security;
create policy "clinic_read" on public.clinics for select to authenticated using (id in (select public.my_clinic_ids()));
create policy "clinic_update" on public.clinics for update to authenticated
  using (id in (select clinic_id from public.clinic_members where user_id = auth.uid() and role = 'owner'))
  with check (id in (select clinic_id from public.clinic_members where user_id = auth.uid() and role = 'owner'));

alter table public.clinic_members enable row level security;
create policy "members_read" on public.clinic_members for select to authenticated using (clinic_id in (select public.my_clinic_ids()));
create policy "members_update_self" on public.clinic_members for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid() and role = (select m.role from public.clinic_members m where m.user_id = auth.uid() and m.clinic_id = clinic_members.clinic_id));

-- Novo usuário => cria clínica, vínculo e dados iniciais
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare cid uuid; meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
begin
  insert into public.clinics(name) values (coalesce(nullif(meta->>'clinic_name',''), 'Meu Consultório')) returning id into cid;
  insert into public.clinic_members(clinic_id, user_id, role, full_name, council_number, council_uf)
  values (cid, new.id, 'owner', coalesce(meta->>'full_name',''), meta->>'council_number', meta->>'council_uf');

  insert into public.procedures(clinic_id, name, category, duration_min, material_cost, hour_cost, price) values
   (cid,'Consulta / Avaliação','Clínica geral',30,5,120,150),
   (cid,'Profilaxia e raspagem supragengival','Periodontia',45,25,120,220),
   (cid,'Restauração em resina – 1 face','Dentística',40,35,120,250),
   (cid,'Restauração em resina – 2 faces','Dentística',50,45,120,320),
   (cid,'Exodontia simples','Cirurgia',40,30,120,280),
   (cid,'Tratamento endodôntico – unirradicular','Endodontia',60,60,120,750),
   (cid,'Tratamento endodôntico – multirradicular','Endodontia',90,90,120,1200),
   (cid,'Clareamento de consultório','Estética',90,180,120,900),
   (cid,'Coroa cerâmica','Prótese',60,450,120,1800),
   (cid,'Aplicação tópica de flúor','Prevenção',15,8,120,80);

  insert into public.document_templates(clinic_id, doc_type, title, content) values
   (cid,'receituario','Analgesia pós-exodontia','<p><b>Uso oral</b></p><p>1. Dipirona sódica 500 mg ———— 12 comprimidos<br>Tomar 1 comprimido de 6 em 6 horas, em caso de dor, por até 3 dias.</p>'),
   (cid,'receituario','Antibioticoterapia – amoxicilina','<p><b>Uso oral</b></p><p>1. Amoxicilina 500 mg ———— 21 cápsulas<br>Tomar 1 cápsula de 8 em 8 horas por 7 dias.</p>'),
   (cid,'receituario','Bochecho com clorexidina','<p><b>Uso tópico</b></p><p>1. Digluconato de clorexidina 0,12% ———— 1 frasco<br>Bochechar 15 mL por 1 minuto, de 12 em 12 horas, por 7 dias. Não engolir.</p>'),
   (cid,'atestado','Atestado de comparecimento','<p>Atesto, para os devidos fins, que o(a) paciente <b>{paciente}</b> esteve sob atendimento odontológico nesta data, no período das ____ às ____ horas.</p>'),
   (cid,'atestado','Afastamento','<p>Atesto que o(a) paciente <b>{paciente}</b> necessita de afastamento de suas atividades por ___ dia(s), a partir desta data, por motivo de tratamento odontológico.</p><p>CID: ______</p>'),
   (cid,'exames','Radiografia panorâmica','<p>Solicito:</p><p>• Radiografia panorâmica</p><p>Indicação clínica: avaliação geral.</p>');

  insert into public.insurances(clinic_id, name) values (cid, 'Particular');
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_user();
;
