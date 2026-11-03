-- Migração 20261103060923 · clinic_logo
alter table public.clinics add column if not exists logo_url text check (logo_url is null or (logo_url ~ '^data:image/(svg\+xml|png|jpeg|webp);base64,' and length(logo_url) < 400000));
create or replace function public.public_clinic(p_slug text) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'id', c.id, 'slug', c.slug, 'name', c.name, 'city', c.city, 'state', c.state, 'address', c.address, 'phone', c.phone, 'note', c.booking_note, 'logo_url', c.logo_url,
    'professionals', coalesce((select jsonb_agg(jsonb_build_object('user_id', m.user_id, 'full_name', m.full_name, 'council', m.council, 'council_number', m.council_number, 'council_uf', m.council_uf,
        'specialty', m.specialty, 'profession', m.profession, 'bio', m.bio, 'online', m.accepts_online and m.meet_url is not null, 'presencial', m.accepts_presencial, 'slot_min', m.slot_min, 'online_price', m.online_price) order by m.full_name)
      from public.clinic_members m where m.clinic_id = c.id and m.role in ('owner','dentista')
        and exists (select 1 from public.availability a where a.professional_id = m.user_id and a.clinic_id = c.id)), '[]'::jsonb))
  from public.clinics c where c.slug = lower(trim(p_slug)) and c.public_booking
$$;
update public.clinics set name = 'MH.Cuidar', address = 'Avenida Paulo Souto, 34 – CEP 44360-000', city = 'Muritiba', state = 'BA', phone = '75991815612', slug = 'mhcuidar'
where id = (select m.clinic_id from public.clinic_members m join auth.users u on u.id = m.user_id where u.email = 'mh.cuidarsaude@gmail.com' and m.role = 'owner');
;
