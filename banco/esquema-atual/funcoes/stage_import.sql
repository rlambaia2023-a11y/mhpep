CREATE OR REPLACE FUNCTION public.stage_import(p_key text, p_source text, p_payload jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare k public.import_keys; sid uuid;
begin
  select * into k from public.import_keys where key_hash = encode(extensions.digest(p_key, 'sha256'), 'hex') for update;
  if not found or k.used_at is not null or k.expires_at < now() then raise exception 'Chave de importação inválida ou expirada' using errcode = 'P0001'; end if;
  if pg_column_size(p_payload) > 5000000 then raise exception 'Arquivo grande demais' using errcode = 'P0001'; end if;
  insert into public.import_staging(source, payload) values (left(p_source, 60), p_payload) returning id into sid;
  update public.import_keys set used_at = now() where key_hash = k.key_hash;
  return sid;
end $function$;

