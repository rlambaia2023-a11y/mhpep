-- Migração 20261103011336 · fix_members_update_policy
alter policy "members_update_self" on public.clinic_members
  using (user_id = auth.uid()) with check (user_id = auth.uid());

create or replace function public.protect_member_fields() returns trigger
language plpgsql set search_path = public as $$
begin
  if auth.role() = 'authenticated' and (new.role is distinct from old.role or new.clinic_id is distinct from old.clinic_id or new.user_id is distinct from old.user_id) then
    raise exception 'Não é permitido alterar papel ou vínculo da clínica.';
  end if;
  return new;
end $$;
revoke execute on function public.protect_member_fields() from public, anon, authenticated;
create trigger trg_protect_member before update on public.clinic_members
for each row execute function public.protect_member_fields();
;
