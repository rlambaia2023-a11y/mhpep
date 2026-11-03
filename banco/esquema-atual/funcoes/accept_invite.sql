CREATE OR REPLACE FUNCTION public.accept_invite(p_code text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare nm text;
begin
  if auth.uid() is null then raise exception 'Faça login primeiro'; end if;
  select raw_user_meta_data->>'full_name' into nm from auth.users where id = auth.uid();
  return public._join_clinic(auth.uid(), p_code, nm, null, null);
end $function$;

