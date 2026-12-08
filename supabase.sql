-- Render Arşivi: Supabase kurulumu
-- SQL Editor'a yapıştırıp "Run" de. Tekrar çalıştırmak zararsız.

create table if not exists public.projects (
  id text primary key,
  owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  folder text,
  software text default 'Blender',
  created bigint default (extract(epoch from now()) * 1000)::bigint
);

create table if not exists public.groups (
  id text primary key,
  owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  project text not null references public.projects(id) on delete cascade,
  n int not null,
  name text not null,
  created bigint default (extract(epoch from now()) * 1000)::bigint
);

create table if not exists public.renders (
  id text primary key,
  owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  project text not null references public.projects(id) on delete cascade,
  grp text references public.groups(id) on delete set null,
  fav boolean not null default false,
  date text,
  path text,
  name text,
  mtime double precision,
  bytes bigint,
  full_path text,
  thumb_path text,
  sig text,
  meta jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

grant select, insert, update, delete on public.projects, public.groups, public.renders to authenticated;

alter table public.projects enable row level security;
alter table public.groups   enable row level security;
alter table public.renders  enable row level security;

drop policy if exists own on public.projects;
drop policy if exists own on public.groups;
drop policy if exists own on public.renders;
create policy own on public.projects for all to authenticated using (owner = auth.uid()) with check (owner = auth.uid());
create policy own on public.groups   for all to authenticated using (owner = auth.uid()) with check (owner = auth.uid());
create policy own on public.renders  for all to authenticated using (owner = auth.uid()) with check (owner = auth.uid());

-- Görseller: gizli bir bucket, her kullanıcı sadece kendi klasörünü görür
insert into storage.buckets (id, name, public) values ('renders', 'renders', false)
on conflict (id) do nothing;

drop policy if exists "renders own read"   on storage.objects;
drop policy if exists "renders own insert" on storage.objects;
drop policy if exists "renders own update" on storage.objects;
drop policy if exists "renders own delete" on storage.objects;
create policy "renders own read"   on storage.objects for select to authenticated using (bucket_id = 'renders' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "renders own insert" on storage.objects for insert to authenticated with check (bucket_id = 'renders' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "renders own update" on storage.objects for update to authenticated using (bucket_id = 'renders' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "renders own delete" on storage.objects for delete to authenticated using (bucket_id = 'renders' and (storage.foldername(name))[1] = auth.uid()::text);
