-- Migração 20261103072939 · public_clinic_theme
CREATE OR REPLACE FUNCTION public.public_clinic(p_slug text)
 RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
  select jsonb_build_object(
    'id', c.id, 'slug', c.slug, 'name', c.name, 'city', c.city, 'state', c.state, 'address', c.address, 'phone', c.phone, 'note', c.booking_note, 'logo_url', c.logo_url,
    'theme_primary', c.theme_primary, 'theme_accent', c.theme_accent,
    'requires_approval', c.booking_requires_approval,
    'professionals', coalesce((select jsonb_agg(jsonb_build_object('user_id', m.user_id, 'full_name', m.full_name, 'council', m.council, 'council_number', m.council_number, 'council_uf', m.council_uf,
        'specialty', m.specialty, 'profession', m.profession, 'bio', m.bio, 'online', m.accepts_online and (m.meet_url is not null or c.booking_requires_approval), 'presencial', m.accepts_presencial, 'slot_min', m.slot_min, 'online_price', m.online_price) order by m.full_name)
      from public.clinic_members m where m.clinic_id = c.id and m.role in ('owner','dentista')
        and exists (select 1 from public.availability a where a.professional_id = m.user_id and a.clinic_id = c.id)), '[]'::jsonb))
  from public.clinics c where c.slug = lower(trim(p_slug)) and c.public_booking
$function$;
;
