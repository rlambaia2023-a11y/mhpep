CREATE OR REPLACE FUNCTION public.checkin_limits()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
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
end $function$;

