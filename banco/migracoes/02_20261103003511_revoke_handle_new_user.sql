-- Migração 20261103003511 · revoke_handle_new_user
revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.apply_stock_movement() from public, anon, authenticated;
;
