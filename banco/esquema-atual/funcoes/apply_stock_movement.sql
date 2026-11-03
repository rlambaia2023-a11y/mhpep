CREATE OR REPLACE FUNCTION public.apply_stock_movement()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
begin
  update public.stock_items
     set quantity = case new.kind when 'entrada' then quantity + new.quantity
                                  when 'saida' then quantity - new.quantity
                                  else new.quantity end
   where id = new.item_id and clinic_id = new.clinic_id;
  return new;
end $function$;

