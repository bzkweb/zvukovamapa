-- =====================================================================
--  Mapa Dúbravica – nastavenie databázy v Supabase
--  Pred spustením nahraďte  SEM_VAS_EMAIL  vaším e-mailom (2× nižšie).
--  Spustite celé naraz v Supabase: SQL Editor → New query → Run.
-- =====================================================================

-- Tabuľka bodov
create table if not exists public.body (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  lng         double precision not null check (lng between 19.25 and 19.30),   -- len okolie Dúbravice
  lat         double precision not null check (lat between 48.66 and 48.70),
  nazov       text not null check (char_length(nazov) between 1 and 80),
  info        text check (info is null or char_length(info) <= 600),
  zvuk        text check (zvuk is null or zvuk ~ '^[A-Za-z0-9-]+\.mp3$')
);

alter table public.body enable row level security;

-- Čítať a pridávať môže ktokoľvek, mazať iba správca
create policy "body: citat moze kazdy"   on public.body for select to anon, authenticated using (true);
create policy "body: pridat moze kazdy"  on public.body for insert to anon, authenticated with check (true);
create policy "body: mazat iba spravca"  on public.body for delete to authenticated
  using ((auth.jwt() ->> 'email') = 'martinbizik@icloud.com');

-- Úložisko zvukov: iba MP3, max. 10 MB
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('zvuky', 'zvuky', true, 10485760, array['audio/mpeg'])
on conflict (id) do update set public = true, file_size_limit = 10485760, allowed_mime_types = array['audio/mpeg'];

create policy "zvuky: nahrat moze kazdy" on storage.objects for insert to anon, authenticated
  with check (bucket_id = 'zvuky');
create policy "zvuky: mazat iba spravca" on storage.objects for delete to authenticated
  using (bucket_id = 'zvuky' and (auth.jwt() ->> 'email') = 'martinbizik@icloud.com');
