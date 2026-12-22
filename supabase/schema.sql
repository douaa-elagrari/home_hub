-- =============================================================================
-- HomeHub – Supabase schema (run once in the SQL editor of your project).
-- Mirrors lib/data/local/schema.dart. Safe to re-run.
--
-- Sync contract
--   * Rows are created on devices with UUID ids; the client upserts them.
--   * created_at / updated_at are client ISO-8601 strings (kept as text so the
--     exact format round-trips for last-write-wins comparisons).
--   * synced_at is set by the server (clock_timestamp) on every write and is
--     the cursor devices use to pull changes.
--   * deleted = 1 is a tombstone; rows are never hard-deleted by clients.
-- Security
--   * Row Level Security on every table: users only write rows they own.
--   * Older writes never overwrite newer ones (server-side LWW trigger).
--   * Role / identity columns of a profile cannot be changed by the client.
-- =============================================================================

-- ---------------------------------------------------------------- tables
create table if not exists public.profiles (
  id uuid primary key,
  owner_id uuid not null,
  auth_uid uuid unique references auth.users(id) on delete set null,
  role text not null default 'client' check (role in ('client','freelancer','company')),
  username text not null unique check (char_length(username) between 3 and 30),
  email text not null unique check (char_length(email) <= 254),
  full_name text default '' check (char_length(full_name) <= 80),
  phone text default '' check (char_length(phone) <= 20),
  city text default '' check (char_length(city) <= 60),
  address text default '' check (char_length(address) <= 200),
  profession text default '' check (char_length(profession) <= 60),
  company_name text default '' check (char_length(company_name) <= 80),
  vat_number text default '' check (char_length(vat_number) <= 30),
  description text default '' check (char_length(description) <= 600),
  avatar text,
  hourly_rate double precision default 0 check (hourly_rate >= 0),
  created_at text not null,
  updated_at text not null,
  deleted smallint not null default 0,
  synced_at timestamptz not null default clock_timestamp(),
  check (owner_id = id)
);

create table if not exists public.services (
  id uuid primary key,
  owner_id uuid not null references public.profiles(id),
  title text not null check (char_length(title) between 1 and 120),
  description text default '' check (char_length(description) <= 1000),
  category text default '' check (char_length(category) <= 40),
  price double precision default 0 check (price >= 0),
  created_at text not null, updated_at text not null,
  deleted smallint not null default 0,
  synced_at timestamptz not null default clock_timestamp()
);

create table if not exists public.products (
  id uuid primary key,
  owner_id uuid not null references public.profiles(id),
  name text not null check (char_length(name) between 1 and 120),
  description text default '' check (char_length(description) <= 1000),
  category text default '' check (char_length(category) <= 40),
  price double precision default 0 check (price >= 0),
  image text,
  stock integer default 0 check (stock >= 0),
  created_at text not null, updated_at text not null,
  deleted smallint not null default 0,
  synced_at timestamptz not null default clock_timestamp()
);

create table if not exists public.projects (
  id uuid primary key,
  owner_id uuid not null references public.profiles(id),
  title text not null check (char_length(title) between 1 and 120),
  description text default '' check (char_length(description) <= 2000),
  location text default '',
  surface text default '',
  images text default '[]',
  created_at text not null, updated_at text not null,
  deleted smallint not null default 0,
  synced_at timestamptz not null default clock_timestamp()
);

create table if not exists public.offers (
  id uuid primary key,
  owner_id uuid not null references public.profiles(id),
  title text not null check (char_length(title) between 1 and 120),
  description text default '' check (char_length(description) <= 500),
  discount double precision not null check (discount > 0 and discount <= 100),
  image text,
  expires_at text not null,
  created_at text not null, updated_at text not null,
  deleted smallint not null default 0,
  synced_at timestamptz not null default clock_timestamp()
);

create table if not exists public.documents (
  id uuid primary key,
  owner_id uuid not null references public.profiles(id),
  title text not null check (char_length(title) between 1 and 120),
  description text default '' check (char_length(description) <= 500),
  link text not null check (link like 'https://%'),
  image text,
  created_at text not null, updated_at text not null,
  deleted smallint not null default 0,
  synced_at timestamptz not null default clock_timestamp()
);

create table if not exists public.reviews (
  id uuid primary key,
  owner_id uuid not null references public.profiles(id),
  provider_id uuid not null references public.profiles(id),
  rating double precision not null check (rating >= 1 and rating <= 5),
  comment text default '' check (char_length(comment) <= 500),
  created_at text not null, updated_at text not null,
  deleted smallint not null default 0,
  synced_at timestamptz not null default clock_timestamp(),
  unique (owner_id, provider_id),
  check (owner_id <> provider_id)
);

create table if not exists public.favorites (
  id uuid primary key,
  owner_id uuid not null references public.profiles(id),
  item_type text not null check (item_type in ('provider','product')),
  item_id uuid not null,
  created_at text not null, updated_at text not null,
  deleted smallint not null default 0,
  synced_at timestamptz not null default clock_timestamp(),
  unique (owner_id, item_type, item_id)
);

create table if not exists public.orders (
  id uuid primary key,
  owner_id uuid not null references public.profiles(id),
  provider_id uuid not null references public.profiles(id),
  kind text not null check (kind in ('service','product')),
  item_id uuid not null,
  item_title text not null,
  quantity integer default 1 check (quantity between 1 and 999),
  total double precision default 0 check (total >= 0),
  note text default '' check (char_length(note) <= 500),
  address text default '' check (char_length(address) <= 200),
  phone text default '',
  scheduled_for text,
  status text not null default 'pending' check (status in ('pending','accepted','declined','completed','cancelled')),
  created_at text not null, updated_at text not null,
  deleted smallint not null default 0,
  synced_at timestamptz not null default clock_timestamp(),
  check (owner_id <> provider_id)
);

create table if not exists public.notifications (
  id uuid primary key,
  owner_id uuid not null references public.profiles(id),
  recipient_id uuid not null references public.profiles(id),
  title text not null check (char_length(title) <= 120),
  body text default '' check (char_length(body) <= 500),
  is_read smallint default 0,
  created_at text not null, updated_at text not null,
  deleted smallint not null default 0,
  synced_at timestamptz not null default clock_timestamp()
);

-- ---------------------------------------------------------------- helpers
create or replace function public.current_profile_id() returns uuid
language sql stable security definer set search_path = public as $$
  select id from public.profiles where auth_uid = auth.uid() limit 1
$$;

create or replace function public.current_profile_role() returns text
language sql stable security definer set search_path = public as $$
  select role from public.profiles where auth_uid = auth.uid() limit 1
$$;

create or replace function public.is_professional(p uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = p and role in ('freelancer','company') and deleted = 0)
$$;

-- Bumps synced_at and enforces last-write-wins on the server.
create or replace function public.hh_before_write() returns trigger
language plpgsql as $$
begin
  if tg_op = 'UPDATE' and new.updated_at < old.updated_at then
    return old; -- stale write from an outdated device: keep the newer row
  end if;
  new.synced_at := clock_timestamp();
  return new;
end $$;

-- Profiles: identity and role are immutable from the client.
create or replace function public.hh_protect_profile() returns trigger
language plpgsql as $$
begin
  if new.role <> old.role or new.id <> old.id
     or (old.auth_uid is not null and new.auth_uid is distinct from old.auth_uid) then
    raise exception 'profile identity cannot be changed';
  end if;
  return new;
end $$;

-- Orders: a provider may only move pending -> accepted/declined and
-- accepted -> completed; a client may only cancel an open order.
create or replace function public.hh_protect_order() returns trigger
language plpgsql security definer set search_path = public as $$
declare me uuid := public.current_profile_id();
begin
  if new.owner_id <> old.owner_id or new.provider_id <> old.provider_id
     or new.item_id <> old.item_id or new.total <> old.total
     or new.quantity <> old.quantity or new.item_title <> old.item_title then
    raise exception 'order core fields are immutable';
  end if;
  if new.status <> old.status then
    if me = old.provider_id then
      -- pending -> completed is accepted too: the app enforces the
      -- accepted step locally, but an offline device may sync both at once.
      if not ((old.status = 'pending' and new.status in ('accepted','declined','completed'))
              or (old.status = 'accepted' and new.status = 'completed')) then
        raise exception 'invalid status change for provider';
      end if;
    elsif me = old.owner_id then
      if not (old.status in ('pending','accepted') and new.status = 'cancelled') then
        raise exception 'clients can only cancel an open order';
      end if;
    else
      raise exception 'not a party to this order';
    end if;
  end if;
  return new;
end $$;

-- Orders: provider, title and total always come from the stored listing.
create or replace function public.hh_validate_order() returns trigger
language plpgsql security definer set search_path = public as $$
declare item_owner uuid; item_title text; item_price double precision; item_stock integer;
begin
  -- Sync pushes are upserts: an existing order goes through hh_protect_order.
  if exists (select 1 from public.orders where id = new.id) then
    return new;
  end if;
  if new.kind = 'product' then
    select owner_id, name, price, stock into item_owner, item_title, item_price, item_stock
      from public.products where id = new.item_id and deleted = 0;
    if item_stock is not null and item_stock < new.quantity then
      raise exception 'out of stock';
    end if;
  else
    select owner_id, title, price into item_owner, item_title, item_price
      from public.services where id = new.item_id and deleted = 0;
  end if;
  if item_owner is null or not public.is_professional(item_owner) then
    raise exception 'listing not available';
  end if;
  if item_owner = new.owner_id then
    raise exception 'cannot order own listing';
  end if;
  new.provider_id := item_owner;
  new.item_title := item_title;
  new.total := item_price * new.quantity;
  -- A client may cancel before the first sync; anything else starts pending.
  new.status := case when new.status = 'cancelled' then 'cancelled' else 'pending' end;
  return new;
end $$;

do $$
declare t text;
begin
  foreach t in array array['profiles','services','products','projects','offers','documents','reviews','favorites','orders','notifications'] loop
    execute format('drop trigger if exists hh_before_write on public.%I', t);
    execute format('create trigger hh_before_write before insert or update on public.%I for each row execute function public.hh_before_write()', t);
    execute format('create index if not exists %I on public.%I (synced_at)', 'idx_' || t || '_synced', t);
    execute format('create index if not exists %I on public.%I (owner_id)', 'idx_' || t || '_owner', t);
    execute format('alter table public.%I enable row level security', t);
  end loop;
end $$;

drop trigger if exists hh_protect_profile on public.profiles;
create trigger hh_protect_profile before update on public.profiles for each row execute function public.hh_protect_profile();
drop trigger if exists hh_validate_order on public.orders;
create trigger hh_validate_order before insert on public.orders for each row execute function public.hh_validate_order();
drop trigger if exists hh_protect_order on public.orders;
create trigger hh_protect_order before update on public.orders for each row execute function public.hh_protect_order();

-- ---------------------------------------------------------------- RLS policies
-- Profiles: professionals are public; clients are visible to themselves and
-- to professionals they placed an order with (privacy of client e-mails).
drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles for select to authenticated using (
  role <> 'client' or auth_uid = auth.uid()
  or exists (select 1 from public.orders o where o.owner_id = profiles.id and o.provider_id = public.current_profile_id())
);
drop policy if exists profiles_insert on public.profiles;
create policy profiles_insert on public.profiles for insert to authenticated with check (auth_uid = auth.uid());
drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles for update to authenticated
  using (auth_uid = auth.uid()) with check (auth_uid = auth.uid());

-- Public catalogue tables: readable by every signed-in user, writable by
-- the owner. Only professionals publish listings; only companies sell
-- products; reviews must target a professional.
do $$
declare t text; extra text;
begin
  foreach t in array array['services','products','projects','offers','documents','reviews'] loop
    extra := case t
      when 'products' then ' and public.current_profile_role() = ''company'''
      when 'reviews'  then ' and public.is_professional(provider_id)'
      else ' and public.current_profile_role() in (''freelancer'',''company'')'
    end;
    execute format('drop policy if exists %I on public.%I', t || '_select', t);
    execute format('create policy %I on public.%I for select to authenticated using (true)', t || '_select', t);
    execute format('drop policy if exists %I on public.%I', t || '_insert', t);
    execute format('create policy %I on public.%I for insert to authenticated with check (owner_id = public.current_profile_id()%s)', t || '_insert', t, extra);
    execute format('drop policy if exists %I on public.%I', t || '_update', t);
    execute format('create policy %I on public.%I for update to authenticated using (owner_id = public.current_profile_id()) with check (owner_id = public.current_profile_id())', t || '_update', t);
  end loop;
end $$;

-- Favorites: private.
drop policy if exists favorites_all on public.favorites;
create policy favorites_all on public.favorites for all to authenticated
  using (owner_id = public.current_profile_id()) with check (owner_id = public.current_profile_id());

-- Orders: visible to both parties; created by the client.
drop policy if exists orders_select on public.orders;
create policy orders_select on public.orders for select to authenticated
  using (public.current_profile_id() in (owner_id, provider_id));
drop policy if exists orders_insert on public.orders;
create policy orders_insert on public.orders for insert to authenticated
  with check (owner_id = public.current_profile_id() and status = 'pending');
drop policy if exists orders_update on public.orders;
create policy orders_update on public.orders for update to authenticated
  using (public.current_profile_id() in (owner_id, provider_id))
  with check (public.current_profile_id() in (owner_id, provider_id));

-- Notifications: sender writes, recipient reads / marks as read.
drop policy if exists notifications_select on public.notifications;
create policy notifications_select on public.notifications for select to authenticated
  using (public.current_profile_id() in (owner_id, recipient_id));
drop policy if exists notifications_insert on public.notifications;
create policy notifications_insert on public.notifications for insert to authenticated
  with check (
    owner_id = public.current_profile_id()
    and title like 'notif%'
    and exists (select 1 from public.orders o
                where (o.owner_id = notifications.owner_id and o.provider_id = notifications.recipient_id)
                   or (o.provider_id = notifications.owner_id and o.owner_id = notifications.recipient_id))
  );
drop policy if exists notifications_update on public.notifications;
create policy notifications_update on public.notifications for update to authenticated
  using (public.current_profile_id() in (owner_id, recipient_id))
  with check (public.current_profile_id() in (owner_id, recipient_id));

-- ---------------------------------------------------------------- storage
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('media', 'media', true, 8388608, array['image/jpeg','image/png','image/webp','image/heic'])
on conflict (id) do nothing;

drop policy if exists media_read on storage.objects;
create policy media_read on storage.objects for select using (bucket_id = 'media');
drop policy if exists media_insert on storage.objects;
create policy media_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'media' and (storage.foldername(name))[1] = public.current_profile_id()::text);
drop policy if exists media_delete on storage.objects;
create policy media_delete on storage.objects for delete to authenticated
  using (bucket_id = 'media' and (storage.foldername(name))[1] = public.current_profile_id()::text);

-- ---------------------------------------------------------------- realtime
-- Live updates for the app and the website. Realtime applies the same Row
-- Level Security as normal reads, so users only hear about rows they may see.
do $$
declare t text;
begin
  foreach t in array array['profiles','services','products','projects','offers','documents','reviews','favorites','orders','notifications'] loop
    if not exists (select 1 from pg_publication_tables
                   where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;
