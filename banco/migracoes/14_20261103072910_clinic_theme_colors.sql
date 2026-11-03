-- Migração 20261103072910 · clinic_theme_colors
alter table public.clinics add column if not exists theme_primary text check (theme_primary ~ '^#[0-9a-fA-F]{6}$'), add column if not exists theme_accent text check (theme_accent ~ '^#[0-9a-fA-F]{6}$');
update public.clinics set theme_primary = '#8E2A6E', theme_accent = '#E0638F' where slug = 'mhcuidar';
;
