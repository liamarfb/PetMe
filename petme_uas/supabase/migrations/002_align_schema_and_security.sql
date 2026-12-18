-- ============================================================================
-- PetMe Migration 002: Penyelarasan Nama Kolom (sesuai ARCHITECTURE.md),
-- Proteksi Backend wallet_balance, dan Storage Bucket pet-images.
-- Aman dijalankan ulang (idempoten) pada proyek yang sudah menjalankan 001_init.sql.
-- ============================================================================

-- 1. RENAME KOLOM AGAR SELARAS DENGAN docs/ARCHITECTURE.md & docs/TASKS.md
do $$
begin
  -- pets: image_urls -> images
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'pets' and column_name = 'image_urls'
  ) and not exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'pets' and column_name = 'images'
  ) then
    alter table public.pets rename column image_urls to images;
  end if;

  -- adoption_requests: questionnaire -> questionnaire_answers
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'adoption_requests' and column_name = 'questionnaire'
  ) and not exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'adoption_requests' and column_name = 'questionnaire_answers'
  ) then
    alter table public.adoption_requests rename column questionnaire to questionnaire_answers;
  end if;

  -- transactions: auto_complete_at -> auto_release_at
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'transactions' and column_name = 'auto_complete_at'
  ) and not exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'transactions' and column_name = 'auto_release_at'
  ) then
    alter table public.transactions rename column auto_complete_at to auto_release_at;
  end if;

  -- chat_rooms: owner_id -> seller_id
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'chat_rooms' and column_name = 'owner_id'
  ) and not exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'chat_rooms' and column_name = 'seller_id'
  ) then
    alter table public.chat_rooms rename column owner_id to seller_id;
  end if;
end $$;

-- 2. PERBARUI RLS POLICY CHAT_ROOMS & MESSAGES UNTUK KOLOM seller_id
drop policy if exists "chat_rooms_select_participants" on public.chat_rooms;
create policy "chat_rooms_select_participants"
  on public.chat_rooms for select
  using (auth.uid() = buyer_id or auth.uid() = seller_id);

drop policy if exists "messages_select_participants" on public.messages;
create policy "messages_select_participants"
  on public.messages for select
  using (
    exists (
      select 1 from public.chat_rooms r
      where r.id = messages.room_id
        and (auth.uid() = r.buyer_id or auth.uid() = r.seller_id)
    )
  );

drop policy if exists "messages_insert_participants" on public.messages;
create policy "messages_insert_participants"
  on public.messages for insert
  with check (
    auth.uid() = sender_id
    and exists (
      select 1 from public.chat_rooms r
      where r.id = messages.room_id
        and (auth.uid() = r.buyer_id or auth.uid() = r.seller_id)
    )
  );

-- 3. PROTEKSI BACKEND WALLET_BALANCE (READ-ONLY UNTUK KLIEN)
create or replace function public.protect_wallet_balance()
returns trigger
language plpgsql
as $$
begin
  if new.wallet_balance is distinct from old.wallet_balance
     and current_user in ('authenticated', 'anon') then
    raise exception 'wallet_balance tidak dapat diubah secara langsung oleh klien.';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_wallet_balance on public.profiles;
create trigger trg_protect_wallet_balance
  before update on public.profiles
  for each row execute procedure public.protect_wallet_balance();

-- 4. GRANT PRIVILEGES (LEAST PRIVILEGE) & BACKFILL PROFILES
grant usage on schema public to anon, authenticated;
grant select, update on table public.profiles to authenticated;
grant select on table public.pets to anon, authenticated;
grant insert, update, delete on table public.pets to authenticated;
grant select, insert, update on table public.adoption_requests to authenticated;
grant select, insert, update on table public.transactions to authenticated;
grant select, insert on table public.chat_rooms to authenticated;
grant select, insert on table public.messages to authenticated;
grant select, insert, delete on table public.wishlists to authenticated;

-- Pastikan akun yang sudah terlanjur terdaftar di auth.users memiliki baris di profiles
insert into public.profiles (id, full_name)
select id, coalesce(raw_user_meta_data ->> 'full_name', '')
from auth.users
on conflict (id) do nothing;

-- 5. STORAGE BUCKET pet-images & RLS POLICIES
insert into storage.buckets (id, name, public)
values ('pet-images', 'pet-images', true)
on conflict (id) do nothing;

drop policy if exists "pet_images_public_read" on storage.objects;
create policy "pet_images_public_read"
  on storage.objects for select
  using (bucket_id = 'pet-images');

drop policy if exists "pet_images_auth_insert_own" on storage.objects;
create policy "pet_images_auth_insert_own"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'pet-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "pet_images_auth_update_own" on storage.objects;
create policy "pet_images_auth_update_own"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'pet-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "pet_images_auth_delete_own" on storage.objects;
create policy "pet_images_auth_delete_own"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'pet-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
