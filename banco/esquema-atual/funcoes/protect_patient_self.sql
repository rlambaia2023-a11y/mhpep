CREATE OR REPLACE FUNCTION public.protect_patient_self()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare n public.patients;
begin
  if auth.uid() is not null and not exists (select 1 from public.clinic_members m where m.clinic_id = old.clinic_id and m.user_id = auth.uid()) then
    n := new; new := old;
    new.phone := n.phone; new.email := n.email; new.zip := n.zip; new.address := n.address; new.city := n.city; new.state := n.state;
  end if;
  return new;
end $function$;

