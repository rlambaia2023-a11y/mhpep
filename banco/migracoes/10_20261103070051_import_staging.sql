-- Migração 20261103070051 · import_staging
create table if not exists public.import_keys (
  key_hash text primary key, purpose text not null, expires_at timestamptz not null, used_at timestamptz
);
create table if not exists public.import_staging (
  id uuid primary key default gen_random_uuid(), source text not null, payload jsonb not null, created_at timestamptz not null default now()
);
alter table public.import_keys enable row level security;
alter table public.import_staging enable row level security;
-- sem políticas: ninguém lê ou escreve diretamente pela API

create or replace function public.stage_import(p_key text, p_source text, p_payload jsonb) returns uuid
language plpgsql security definer set search_path = public, extensions as $$
declare k public.import_keys; sid uuid;
begin
  select * into k from public.import_keys where key_hash = encode(extensions.digest(p_key, 'sha256'), 'hex') for update;
  if not found or k.used_at is not null or k.expires_at < now() then raise exception 'Chave de importação inválida ou expirada' using errcode = 'P0001'; end if;
  if pg_column_size(p_payload) > 5000000 then raise exception 'Arquivo grande demais' using errcode = 'P0001'; end if;
  insert into public.import_staging(source, payload) values (left(p_source, 60), p_payload) returning id into sid;
  update public.import_keys set used_at = now() where key_hash = k.key_hash;
  return sid;
end $$;
revoke all on function public.stage_import(text, text, jsonb) from public;
grant execute on function public.stage_import(text, text, jsonb) to anon, authenticated;

insert into public.import_keys(key_hash, purpose, expires_at) values ('82ff4e8e2ca79b92de0f210832ae2424f4d1f0dfeb4872b7b4f0a79073bf40d0', 'TirzTracker → MH.Cuidar', now() + interval '15 minutes');
;
