CREATE OR REPLACE FUNCTION public._join_clinic(p_uid uuid, p_code text, p_name text, p_council_number text, p_council_uf text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare inv public.clinic_invites;
begin
  select * into inv from public.clinic_invites where code = upper(trim(p_code)) and used_at is null and expires_at > now() for update;
  if not found then raise exception 'Convite inválido ou expirado' using errcode = 'P0001'; end if;
  insert into public.clinic_members(clinic_id, user_id, role, profession, full_name, council, council_number, council_uf)
  values (inv.clinic_id, p_uid, inv.role, inv.profession, coalesce(p_name,''), case inv.profession when 'medicina' then 'CRM' when 'odontologia' then 'CRO' else null end, p_council_number, p_council_uf)
  on conflict (clinic_id, user_id) do nothing;
  update public.clinic_invites set used_by = p_uid, used_at = now() where id = inv.id;
  return inv.clinic_id;
end $function$;

