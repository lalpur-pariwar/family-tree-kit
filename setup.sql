-- =====================================================================
--  परिवार वंशावली (Family Tree) — Supabase setup (ek baar chalayein)
--  Supabase Dashboard → SQL Editor → New query → ye poori file paste → Run
--  Dobara chalane par bhi safe hai (data nahi mitata).
-- =====================================================================

-- ---------------------------------------------------------------------
-- STEP 1: SIRF YE HISSA BADLEIN (apni family ki details)
-- ---------------------------------------------------------------------
drop table if exists pg_temp._cfg;
create temp table _cfg as select
  'sharma-parivar.app'::text  as login_domain,    -- koi bhi naam.app (asli domain nahi chahiye); config.js me bhi yahi
  'mukhiya'::text             as master_user,     -- Master login ka username (sab kuch badal sakta hai)
  'parivar'::text             as family_user,     -- Family login ka username (badlaav approval ke liye jaate hain)
  'owner@gmail.com'::text     as owner_email,     -- Site banane wale ka ASLI email (password bhool jaane par reset link yahin aayega)
  'https://YOUR-NAME.github.io/'::text as site_url,          -- aapki site ka pata (aakhir me / ke saath)
  'https://YOUR-REF.supabase.co'::text as supabase_url,      -- Project Settings → API → Project URL
  'sb_publishable_XXXX'::text as anon_key,                   -- Project Settings → API → publishable (anon) key
  'शर्मा परिवार'::text        as family_name_hi,
  'Sharma Pariwar'::text      as family_name_en,
  'मुखिया'::text              as admin_name_hi,   -- family login ke liye jisse sampark karein
  'Mukhiya'::text             as admin_name_en,
  '9999999999'::text          as admin_phone;     -- 10 ank ka mobile

-- ---------------------------------------------------------------------
-- STEP 2: niche kuch na badlein
-- ---------------------------------------------------------------------
create extension if not exists pgcrypto with schema extensions;
create extension if not exists pg_net;

-- ===== tables =====
create table if not exists public.people (
  id           bigint generated always as identity primary key,
  name         text not null check (char_length(trim(name)) between 1 and 100),
  name_hi      text check (name_hi is null or char_length(name_hi) <= 100),
  name_en      text check (name_en is null or char_length(name_en) <= 100),
  parent_id    bigint references public.people(id) on delete set null,
  spouse_name  text check (spouse_name is null or char_length(spouse_name) <= 100),
  birth_year   int  check (birth_year is null or birth_year between 1000 and 2100),
  birth_date   date check (birth_date is null or (birth_date >= '1000-01-01' and birth_date <= current_date)),
  is_deceased  boolean not null default false,
  death_date   date check (death_date is null or (death_date >= '1000-01-01' and death_date <= current_date)),
  gender       text check (gender is null or gender in ('M', 'F')),
  phone        text check (phone is null or phone ~ '^[0-9+() -]{6,20}$'),
  email        text check (email is null or (char_length(email) <= 120 and email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$')),
  address      text check (address is null or char_length(address) <= 300),
  notes        text check (notes is null or char_length(notes) <= 500),
  photo_url    text check (photo_url is null or char_length(photo_url) <= 500),
  sort_order   int,
  created_at   timestamptz not null default now()
);
create index if not exists people_parent_idx on public.people(parent_id);

create table if not exists public.pending_changes (
  id           bigint generated always as identity primary key,
  action       text not null check (action in ('insert', 'update', 'delete', 'reorder')),
  person_id    bigint,
  payload      jsonb not null default '{}'::jsonb check (pg_column_size(payload) < 30000),
  summary      text check (summary is null or char_length(summary) <= 200),
  submitted_by text,
  status       text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  created_at   timestamptz not null default now(),
  decided_at   timestamptz
);

create table if not exists public.app_settings (
  key   text primary key,
  value jsonb not null
);

create table if not exists public.data_ping (
  id int primary key default 1 check (id = 1),
  n  bigint not null default 0
);
insert into public.data_ping (id, n) values (1, 0) on conflict (id) do nothing;

-- kaun Master / Family / Owner hai (emails); browser se padha nahi ja sakta
create table if not exists public.app_roles (
  email text primary key,
  role  text not null check (role in ('owner', 'master', 'editor'))
);

-- ===== roles (STEP 1 se) =====
insert into public.app_roles (email, role)
select lower(master_user || '@' || login_domain), 'master' from _cfg
union all select lower(family_user || '@' || login_domain), 'editor' from _cfg
union all select lower(owner_email), 'owner' from _cfg
on conflict (email) do update set role = excluded.role;

-- ===== role functions =====
create or replace function public.is_master() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.app_roles where email = lower(coalesce(auth.jwt() ->> 'email', '')) and role = 'master')
$$;
create or replace function public.is_editor() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.app_roles where email = lower(coalesce(auth.jwt() ->> 'email', '')) and role in ('master', 'editor'))
$$;
create or replace function public.is_owner() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.app_roles where email = lower(coalesce(auth.jwt() ->> 'email', '')) and role = 'owner')
$$;

-- ===== people triggers =====
create or replace function public.prevent_cycle() returns trigger language plpgsql as $$
declare c bigint := new.parent_id; n int := 0;
begin
  while c is not null and n < 1000 loop
    if c = new.id then raise exception 'Parent apna hi bachha ya pota nahi ho sakta'; end if;
    select parent_id into c from public.people where id = c;
    n := n + 1;
  end loop;
  return new;
end $$;

create or replace function public.set_sort_order() returns trigger language plpgsql as $$
begin
  if tg_op = 'INSERT' and new.sort_order is not null then return new; end if;
  if tg_op = 'UPDATE' and new.parent_id is not distinct from old.parent_id then return new; end if;
  select coalesce(max(sort_order), 0) + 1 into new.sort_order from public.people
  where parent_id is not distinct from new.parent_id and id is distinct from new.id;
  return new;
end $$;

create or replace function public.reparent_children() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update public.people set parent_id = old.parent_id where parent_id = old.id;
  return old;
end $$;

create or replace function public.bump_ping() returns trigger
language plpgsql security definer set search_path = public as $$
begin update public.data_ping set n = n + 1 where id = 1; return null; end $$;

drop trigger if exists people_nocycle on public.people;
create trigger people_nocycle before update on public.people for each row execute function public.prevent_cycle();
drop trigger if exists people_sort_ins on public.people;
create trigger people_sort_ins before insert on public.people for each row execute function public.set_sort_order();
drop trigger if exists people_sort_upd on public.people;
create trigger people_sort_upd before update on public.people for each row execute function public.set_sort_order();
drop trigger if exists people_reparent on public.people;
create trigger people_reparent before delete on public.people for each row execute function public.reparent_children();
drop trigger if exists people_ping on public.people;
create trigger people_ping after insert or update or delete on public.people for each statement execute function public.bump_ping();

-- ===== badlaav (approval workflow) =====
create or replace function public._apply_change(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
declare c public.pending_changes; r public.people; nid bigint;
begin
  select * into c from public.pending_changes where id = p_id and status = 'pending' for update;
  if not found then raise exception 'change not found or already decided'; end if;
  r := jsonb_populate_record(null::public.people, c.payload);
  if c.action = 'insert' then
    insert into public.people (name, name_hi, name_en, parent_id, spouse_name, birth_date, notes, photo_url, phone, email, address, is_deceased, death_date, gender)
    values (r.name, r.name_hi, r.name_en, r.parent_id, r.spouse_name, r.birth_date, r.notes, r.photo_url, r.phone, r.email, r.address, coalesce(r.is_deceased, false), r.death_date, r.gender) returning id into nid;
    -- 'upar' parent jodna: naya vyakti adopt_child (jiska abhi koi parent nahi) ka parent ban jaye
    if c.payload ? 'adopt_child' then
      update public.people set parent_id = nid where id = (c.payload->>'adopt_child')::bigint and parent_id is null and id <> nid;
    end if;
  elsif c.action = 'update' then
    update public.people p set name = r.name, name_hi = r.name_hi, name_en = r.name_en, parent_id = r.parent_id, spouse_name = r.spouse_name,
      birth_date = r.birth_date, notes = r.notes, phone = r.phone, email = r.email, address = r.address,
      is_deceased = coalesce(r.is_deceased, false), death_date = r.death_date,
      gender = case when c.payload ? 'gender' then r.gender else p.gender end,
      photo_url = case when c.payload ? 'photo_url' then r.photo_url else p.photo_url end
    where p.id = c.person_id;
  elsif c.action = 'delete' then
    delete from public.people where id = c.person_id;
  elsif c.action = 'reorder' then
    update public.people p set sort_order = u.ord
    from jsonb_array_elements_text(c.payload -> 'ids') with ordinality as u(id, ord) where p.id = u.id::bigint;
  end if;
  update public.pending_changes set status = 'approved', decided_at = now() where id = p_id;
end $$;

create or replace function public.submit_change(p_action text, p_person bigint, p_payload jsonb, p_summary text) returns bigint
language plpgsql security definer set search_path = public as $$
declare nid bigint; need boolean;
begin
  if not public.is_editor() then raise exception 'login required'; end if;
  if (select count(*) from public.pending_changes where status = 'pending') >= 300 then raise exception 'too many pending changes'; end if;
  insert into public.pending_changes (action, person_id, payload, summary, submitted_by)
  values (p_action, p_person, coalesce(p_payload, '{}'), left(p_summary, 200), split_part(auth.jwt() ->> 'email', '@', 1))
  returning id into nid;
  select coalesce((select (value)::text = 'true' from public.app_settings where key = 'require_approval'), true) into need;
  if not need then perform public._apply_change(nid); end if;
  return nid;
end $$;

create or replace function public.approve_change(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_master() then raise exception 'master login required'; end if;
  perform public._apply_change(p_id);
end $$;

create or replace function public.reject_change(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_master() then raise exception 'master login required'; end if;
  update public.pending_changes set status = 'rejected', decided_at = now() where id = p_id and status = 'pending';
end $$;

create or replace function public.reorder_children(ids bigint[]) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_master() then raise exception 'master login required'; end if;
  if ids is null or coalesce(array_length(ids, 1), 0) = 0 or array_length(ids, 1) > 500 then raise exception 'galat input'; end if;
  update public.people p set sort_order = u.ord from unnest(ids) with ordinality as u(id, ord) where p.id = u.id;
end $$;

-- ===== settings (Master) =====
create or replace function public.set_require_approval(p_on boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_master() then raise exception 'master login required'; end if;
  insert into public.app_settings (key, value) values ('require_approval', to_jsonb(p_on))
  on conflict (key) do update set value = excluded.value;
end $$;

create or replace function public.set_family(p_name_hi text, p_name_en text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v jsonb;
begin
  if not public.is_master() then raise exception 'Only master can change family name'; end if;
  if coalesce(trim(p_name_hi), '') = '' and coalesce(trim(p_name_en), '') = '' then raise exception 'Family name required'; end if;
  v := jsonb_build_object('name_hi', left(trim(coalesce(p_name_hi, '')), 60), 'name_en', left(trim(coalesce(p_name_en, '')), 60), 'updated_at', now());
  insert into public.app_settings (key, value) values ('family', v) on conflict (key) do update set value = excluded.value;
  return v;
end $$;

create or replace function public.set_admin(p_name_hi text, p_name_en text, p_phone text, p_wa text default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v jsonb;
begin
  if not public.is_master() then raise exception 'Only master can change admin'; end if;
  p_phone := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
  if length(p_phone) = 12 and left(p_phone, 2) = '91' then p_phone := substr(p_phone, 3); end if;
  if p_phone !~ '^[6-9][0-9]{9}$' then raise exception 'Invalid mobile number'; end if;
  p_wa := regexp_replace(coalesce(p_wa, ''), '\D', '', 'g');
  if length(p_wa) = 12 and left(p_wa, 2) = '91' then p_wa := substr(p_wa, 3); end if;
  if p_wa = '' then p_wa := p_phone; end if;
  if p_wa !~ '^[6-9][0-9]{9}$' then raise exception 'Invalid WhatsApp number'; end if;
  if coalesce(trim(p_name_hi), '') = '' and coalesce(trim(p_name_en), '') = '' then raise exception 'Admin name required'; end if;
  v := jsonb_build_object('name_hi', left(trim(coalesce(p_name_hi, '')), 60), 'name_en', left(trim(coalesce(p_name_en, '')), 60), 'phone', p_phone, 'wa', p_wa, 'updated_at', now());
  insert into public.app_settings (key, value) values ('admin', v) on conflict (key) do update set value = excluded.value;
  return v;
end $$;

-- ===== password: owner (asli email wala) Master/Family ka password badal sakta hai =====
create or replace function public.set_account_password(p_account text, p_new text) returns void
language plpgsql security definer set search_path = public, extensions as $$
declare target text;
begin
  if not public.is_owner() then raise exception 'not allowed'; end if;
  if p_new is null or char_length(p_new) < 6 then raise exception 'password too short (min 6)'; end if;
  target := case p_account
    when 'master' then (select email from public.app_roles where role = 'master' order by email limit 1)
    when 'family' then (select email from public.app_roles where role = 'editor' order by email limit 1)
    else null end;
  if target is null then raise exception 'unknown account'; end if;
  update auth.users set encrypted_password = crypt(p_new, gen_salt('bf')), updated_at = now() where email = target;
end $$;

create or replace function public.set_master_password(p_new text) returns void
language plpgsql security definer set search_path = public, extensions as $$
begin perform public.set_account_password('master', p_new); end $$;

-- "password bhool gaye": owner ke asli email par reset link (2 minute me ek baar)
create or replace function public.request_master_reset() returns void
language plpgsql security definer set search_path = public, extensions as $$
declare last timestamptz; cfg jsonb; owner text;
begin
  select (value #>> '{}')::timestamptz into last from public.app_settings where key = 'last_reset_req';
  if last is not null and now() - last < interval '2 minutes' then raise exception 'Please wait 2 minutes before asking again.'; end if;
  select value into cfg from public.app_settings where key = 'reset_cfg';
  select email into owner from public.app_roles where role = 'owner' order by email limit 1;
  if cfg is null or owner is null then raise exception 'reset not configured'; end if;
  insert into public.app_settings (key, value) values ('last_reset_req', to_jsonb(now()::text))
    on conflict (key) do update set value = excluded.value;
  perform net.http_post(
    url := (cfg ->> 'supabase_url') || '/auth/v1/recover?redirect_to=' || replace(replace(replace(cfg ->> 'site_url', ':', '%3A'), '/', '%2F'), '?', '%3F'),
    headers := jsonb_build_object('apikey', cfg ->> 'anon_key', 'Content-Type', 'application/json'),
    body := jsonb_build_object('email', owner));
end $$;

-- ===== shuru ki settings =====
insert into public.app_settings (key, value) values ('require_approval', 'true'::jsonb) on conflict (key) do nothing;
insert into public.app_settings (key, value)
  select 'family', jsonb_build_object('name_hi', family_name_hi, 'name_en', family_name_en) from _cfg
  on conflict (key) do update set value = excluded.value;
insert into public.app_settings (key, value)
  select 'admin', jsonb_build_object('name_hi', admin_name_hi, 'name_en', admin_name_en, 'phone', admin_phone, 'wa', admin_phone) from _cfg
  on conflict (key) do update set value = excluded.value;
insert into public.app_settings (key, value)
  select 'reset_cfg', jsonb_build_object('supabase_url', rtrim(supabase_url, '/'), 'anon_key', anon_key, 'site_url', site_url) from _cfg
  on conflict (key) do update set value = excluded.value;

-- ===== security: RLS + permissions =====
alter table public.people          enable row level security;
alter table public.pending_changes enable row level security;
alter table public.app_settings    enable row level security;
alter table public.data_ping       enable row level security;
alter table public.app_roles       enable row level security;

drop policy if exists "public read" on public.people;
create policy "public read" on public.people for select to anon, authenticated using (true);
drop policy if exists "master insert" on public.people;
create policy "master insert" on public.people for insert to authenticated with check (public.is_master());
drop policy if exists "master update" on public.people;
create policy "master update" on public.people for update to authenticated using (public.is_master()) with check (public.is_master());
drop policy if exists "master delete" on public.people;
create policy "master delete" on public.people for delete to authenticated using (public.is_master());
drop policy if exists "master read pending" on public.pending_changes;
create policy "master read pending" on public.pending_changes for select to authenticated using (public.is_master());
drop policy if exists "read settings" on public.app_settings;
create policy "read settings" on public.app_settings for select to anon, authenticated using (true);
drop policy if exists "ping read" on public.data_ping;
create policy "ping read" on public.data_ping for select to anon, authenticated using (true);
-- app_roles: koi policy nahi = browser se na padh sakte, na badal sakte

revoke all on public.people, public.pending_changes, public.app_settings, public.data_ping, public.app_roles from anon, authenticated;
-- bina login: phone/email/pata/janamdin nahi dikhte
grant select (id, name, name_hi, name_en, parent_id, spouse_name, gender, is_deceased, photo_url, sort_order, created_at) on public.people to anon;
grant select, delete on public.people to authenticated;
grant insert (name, name_hi, name_en, parent_id, spouse_name, birth_year, birth_date, is_deceased, death_date, gender, phone, email, address, notes, photo_url, sort_order)
  on public.people to authenticated;
grant update (name, name_hi, name_en, parent_id, spouse_name, birth_date, is_deceased, death_date, gender, phone, email, address, notes, photo_url)
  on public.people to authenticated;
grant select on public.pending_changes to authenticated;
grant select on public.app_settings, public.data_ping to anon, authenticated;

revoke all on function public._apply_change(bigint) from public, anon, authenticated;
revoke all on function public.set_account_password(text, text), public.set_master_password(text),
  public.submit_change(text, bigint, jsonb, text), public.approve_change(bigint), public.reject_change(bigint),
  public.reorder_children(bigint[]), public.set_require_approval(boolean), public.set_family(text, text),
  public.set_admin(text, text, text, text) from public, anon;
grant execute on function public.set_account_password(text, text), public.set_master_password(text),
  public.submit_change(text, bigint, jsonb, text), public.approve_change(bigint), public.reject_change(bigint),
  public.reorder_children(bigint[]), public.set_require_approval(boolean), public.set_family(text, text),
  public.set_admin(text, text, text, text) to authenticated;
grant execute on function public.request_master_reset() to anon, authenticated;
grant execute on function public.is_master(), public.is_editor(), public.is_owner() to anon, authenticated;

-- ===== photos =====
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', true, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set public = true, file_size_limit = 2097152, allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];
drop policy if exists "editor photo upload" on storage.objects;
create policy "editor photo upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'photos' and public.is_editor());

-- ===== live updates =====
do $$
declare t text;
begin
  foreach t in array array['pending_changes', 'app_settings', 'data_ping'] loop
    if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;

-- ===== jaanch =====
select 'OK — setup ho gaya' as status,
  (select count(*) from public.app_roles) as roles,
  (select value ->> 'name_hi' from public.app_settings where key = 'family') as family;
