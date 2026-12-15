-- Grand Luxury Tree: shared tree storage (photos, music, greeting)
create table if not exists public.tree_photos (
  id uuid primary key default gen_random_uuid(),
  path text not null check (path like 'photos/%'),
  created_at timestamptz not null default now()
);

create table if not exists public.tree_settings (
  id int primary key default 1 check (id = 1),
  line1 text not null default 'Merry' check (char_length(line1) <= 40),
  line2 text not null default 'Christmas' check (char_length(line2) <= 40),
  font_key text not null default 'style1' check (font_key in ('style1','style2','style3','style4','style5')),
  size int not null default 100 check (size between 50 and 250),
  color text not null default '#fceea7' check (color ~ '^#[0-9a-fA-F]{6}$'),
  music_path text check (music_path is null or music_path like 'music/%'),
  updated_at timestamptz not null default now()
);
insert into public.tree_settings (id) values (1) on conflict (id) do nothing;

-- cap the shared tree at 300 photos so it can't be flooded
create or replace function public.tree_photos_cap() returns trigger
language plpgsql set search_path = '' as $$
begin
  if (select count(*) from public.tree_photos) >= 300 then
    raise exception 'tree is full (300 photos)';
  end if;
  return new;
end $$;
drop trigger if exists tree_photos_cap on public.tree_photos;
create trigger tree_photos_cap before insert on public.tree_photos
  for each row execute function public.tree_photos_cap();

create or replace function public.tree_settings_touch() returns trigger
language plpgsql set search_path = '' as $$
begin new.updated_at := now(); return new; end $$;
drop trigger if exists tree_settings_touch on public.tree_settings;
create trigger tree_settings_touch before update on public.tree_settings
  for each row execute function public.tree_settings_touch();

alter table public.tree_photos enable row level security;
alter table public.tree_settings enable row level security;

-- shared tree: anyone with the page can view, add and remove photos, and edit the greeting/music
create policy "tree photos read"   on public.tree_photos for select to anon, authenticated using (true);
create policy "tree photos add"    on public.tree_photos for insert to anon, authenticated with check (path like 'photos/%');
create policy "tree photos remove" on public.tree_photos for delete to anon, authenticated using (true);
create policy "tree settings read" on public.tree_settings for select to anon, authenticated using (true);
create policy "tree settings edit" on public.tree_settings for update to anon, authenticated using (id = 1) with check (id = 1);

-- public bucket: images up to 10 MB, mp3 for music
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('tree', 'tree', true, 10485760, array['image/jpeg','image/png','image/webp','audio/mpeg'])
on conflict (id) do update set public = excluded.public, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

create policy "tree files read"   on storage.objects for select to anon, authenticated using (bucket_id = 'tree');
create policy "tree files add"    on storage.objects for insert to anon, authenticated
  with check (bucket_id = 'tree' and ((storage.foldername(name))[1] in ('photos','music')));
create policy "tree files remove" on storage.objects for delete to anon, authenticated using (bucket_id = 'tree');

-- live updates for everyone viewing the tree
alter publication supabase_realtime add table public.tree_photos, public.tree_settings;
