-- Migration 001: Skema awal KosFinder (tabel profiles, kos, trigger, indeks, dan policy RLS)

create extension if not exists pgcrypto;

-- 1. Tabel profil pemilik (hanya data publik minimal; tanpa email/password)
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null check (char_length(trim(name)) > 0),
  created_at timestamptz not null default now()
);

-- Otomatis membuat profil saat pemilik mendaftar lewat Supabase Auth
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, name)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data->>'name'), ''), split_part(new.email, '@', 1))
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 2. Tabel daftar kos
create table public.kos (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  name text not null check (char_length(trim(name)) > 0),
  area text not null check (char_length(trim(area)) > 0),
  address text not null check (char_length(trim(address)) > 0),
  monthly_price integer not null check (monthly_price > 0),
  type text not null check (type in ('Putra', 'Putri', 'Campur')),
  facilities text[] not null default '{}' check (
    facilities <@ array[
      'WiFi',
      'AC',
      'Kamar Mandi Dalam',
      'Parkir Motor',
      'Dapur',
      'Kasur/Lemari'
    ]::text[]
  ),
  description text not null check (char_length(trim(description)) > 0),
  contact_phone text not null check (contact_phone ~ '^[0-9]{9,}$'),
  available_rooms integer not null check (available_rooms >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Trigger pembaruan updated_at
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger trg_kos_updated_at
  before update on public.kos
  for each row execute function public.set_updated_at();

-- Indeks dasar
create index idx_kos_owner_id on public.kos (owner_id);
create index idx_kos_monthly_price on public.kos (monthly_price);
create index idx_kos_facilities on public.kos using gin (facilities);

-- 3. Row Level Security (RLS)
alter table public.profiles enable row level security;
alter table public.kos enable row level security;

-- Policy profiles: nama pemilik dapat dibaca publik untuk halaman detail kos
create policy "profiles_select_public"
  on public.profiles
  for select
  to anon, authenticated
  using (true);

create policy "profiles_insert_own"
  on public.profiles
  for insert
  to authenticated
  with check (auth.uid() = id);

create policy "profiles_update_own"
  on public.profiles
  for update
  to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Policy kos: publik hanya boleh baca; pemilik hanya boleh kelola kos miliknya sendiri
create policy "kos_select_public"
  on public.kos
  for select
  to anon, authenticated
  using (true);

create policy "kos_insert_own"
  on public.kos
  for insert
  to authenticated
  with check (auth.uid() = owner_id);

create policy "kos_update_own"
  on public.kos
  for update
  to authenticated
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

create policy "kos_delete_own"
  on public.kos
  for delete
  to authenticated
  using (auth.uid() = owner_id);
