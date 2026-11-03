CREATE OR REPLACE FUNCTION public._self_patient(p_uid uuid, p_clinic uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare pid uuid; u auth.users;
begin
  select id into pid from public.patients where user_id = p_uid;
  if pid is not null then
    if not exists (select 1 from public.patients where id = pid and clinic_id = p_clinic) then raise exception 'Sua conta de paciente já está ligada a outra clínica.' using errcode = 'P0001'; end if;
    return pid;
  end if;
  select * into u from auth.users where id = p_uid;
  insert into public.patients(clinic_id, user_id, name, phone, email, birth_date, cpf, origin)
  values (p_clinic, p_uid, coalesce(nullif(u.raw_user_meta_data->>'full_name',''), split_part(u.email,'@',1)),
          nullif(regexp_replace(coalesce(u.raw_user_meta_data->>'phone',''), '\D', '', 'g'), ''), u.email,
          case when (u.raw_user_meta_data->>'birth_date') ~ '^\d{4}-\d{2}-\d{2}$' then (u.raw_user_meta_data->>'birth_date')::date end,
          nullif(regexp_replace(coalesce(u.raw_user_meta_data->>'cpf',''), '\D', '', 'g'), ''), 'Agendamento online')
  returning id into pid;
  return pid;
end $function$;

