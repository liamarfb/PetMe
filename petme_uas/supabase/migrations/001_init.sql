-- ============================================================================
-- PetMe Initial Database Migration (001_init.sql)
-- 7 Tabel + Trigger Auto-Create Profile + Proteksi Wallet + RLS + Storage
-- Selaras dengan docs/ARCHITECTURE.md dan docs/TASKS.md
-- ============================================================================

-- 1. TABEL PROFILES
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  phone text,
  province text,
  city text,
  bank_name text,
  bank_account_number text,
  bank_account_name text,
  wallet_balance numeric(14,2) not null default 0 check (wallet_balance >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 2. TABEL PETS
create table if not exists public.pets (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  category text not null,
  breed text,
  listing_type text not null check (listing_type in ('adoption', 'sale')),
  price numeric(14,2) not null default 0 check (price >= 0),
  status text not null default 'available'
    check (status in ('available', 'reserved', 'adopted', 'sold')),
  description text,
  medical_info text,
  is_vaccinated boolean not null default false,
  province text not null,
  city text not null,
  images text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 3. TABEL ADOPTION_REQUESTS
create table if not exists public.adoption_requests (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  adopter_id uuid not null references public.profiles(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  questionnaire_answers jsonb not null default '{}'::jsonb,
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 4. TABEL TRANSACTIONS (REKBER)
create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete restrict,
  buyer_id uuid not null references public.profiles(id) on delete restrict,
  seller_id uuid not null references public.profiles(id) on delete restrict,
  adoption_request_id uuid references public.adoption_requests(id) on delete set null,
  amount numeric(14,2) not null check (amount >= 0),
  payment_method text not null,
  status text not null default 'pending'
    check (status in ('pending', 'escrow_held', 'delivered', 'completed', 'disputed', 'refunded')),
  delivered_at timestamptz,
  auto_release_at timestamptz,
  complaint_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 5. TABEL CHAT_ROOMS
create table if not exists public.chat_rooms (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  buyer_id uuid not null references public.profiles(id) on delete cascade,
  seller_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (pet_id, buyer_id, seller_id)
);

-- 6. TABEL MESSAGES
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.chat_rooms(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  content text not null,
  created_at timestamptz not null default now()
);

-- 7. TABEL WISHLISTS
create table if not exists public.wishlists (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  pet_id uuid not null references public.pets(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_id, pet_id)
);

-- ============================================================================
-- TRIGGER 1: AUTO-CREATE PROFILE SAAT REGISTER DI SUPABASE AUTH
-- ============================================================================
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- ============================================================================
-- TRIGGER 2: PROTEKSI BACKEND WALLET_BALANCE (READ-ONLY UNTUK KLIEN)
-- Mencegah pengguna mengubah wallet_balance miliknya langsung via REST API.
-- Perubahan saldo hanya diizinkan oleh fungsi SECURITY DEFINER / service_role.
-- ============================================================================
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

-- ============================================================================
-- AKTIFKAN ROW LEVEL SECURITY (RLS) & GRANT PRIVILEGES (LEAST PRIVILEGE)
-- ============================================================================
alter table public.profiles enable row level security;
alter table public.pets enable row level security;
alter table public.adoption_requests enable row level security;
alter table public.transactions enable row level security;
alter table public.chat_rooms enable row level security;
alter table public.messages enable row level security;
alter table public.wishlists enable row level security;

grant usage on schema public to anon, authenticated;
grant select, update on table public.profiles to authenticated;
grant select on table public.pets to anon, authenticated;
grant insert, update, delete on table public.pets to authenticated;
grant select, insert, update on table public.adoption_requests to authenticated;
grant select, insert, update on table public.transactions to authenticated;
grant select, insert on table public.chat_rooms to authenticated;
grant select, insert on table public.messages to authenticated;
grant select, insert, delete on table public.wishlists to authenticated;

-- ============================================================================
-- RLS POLICIES
-- ============================================================================

-- PROFILES: Hanya pemilik akun yang bisa membaca & mengubah profilnya sendiri
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
  on public.profiles for select
  using (auth.uid() = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- PETS: Semua orang (termasuk Guest) bisa melihat katalog; hanya pemilik yang boleh CRUD
drop policy if exists "pets_select_all" on public.pets;
create policy "pets_select_all"
  on public.pets for select
  using (true);

drop policy if exists "pets_insert_own" on public.pets;
create policy "pets_insert_own"
  on public.pets for insert
  with check (auth.uid() = owner_id);

drop policy if exists "pets_update_own" on public.pets;
create policy "pets_update_own"
  on public.pets for update
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

drop policy if exists "pets_delete_own" on public.pets;
create policy "pets_delete_own"
  on public.pets for delete
  using (auth.uid() = owner_id);

-- ADOPTION_REQUESTS: Hanya pengaju & pemilik hewan yang boleh akses
drop policy if exists "adoption_select_participants" on public.adoption_requests;
create policy "adoption_select_participants"
  on public.adoption_requests for select
  using (auth.uid() = adopter_id or auth.uid() = owner_id);

drop policy if exists "adoption_insert_adopter" on public.adoption_requests;
create policy "adoption_insert_adopter"
  on public.adoption_requests for insert
  with check (auth.uid() = adopter_id);

drop policy if exists "adoption_update_participants" on public.adoption_requests;
create policy "adoption_update_participants"
  on public.adoption_requests for update
  using (auth.uid() = owner_id or auth.uid() = adopter_id)
  with check (auth.uid() = owner_id or auth.uid() = adopter_id);

-- TRANSACTIONS: Hanya pembeli & penjual yang boleh akses transaksi miliknya
drop policy if exists "transactions_select_participants" on public.transactions;
create policy "transactions_select_participants"
  on public.transactions for select
  using (auth.uid() = buyer_id or auth.uid() = seller_id);

drop policy if exists "transactions_insert_buyer" on public.transactions;
create policy "transactions_insert_buyer"
  on public.transactions for insert
  with check (auth.uid() = buyer_id);

drop policy if exists "transactions_update_participants" on public.transactions;
create policy "transactions_update_participants"
  on public.transactions for update
  using (auth.uid() = buyer_id or auth.uid() = seller_id)
  with check (auth.uid() = buyer_id or auth.uid() = seller_id);

-- CHAT_ROOMS: Hanya peserta chat yang boleh membaca/membuat ruang chat
drop policy if exists "chat_rooms_select_participants" on public.chat_rooms;
create policy "chat_rooms_select_participants"
  on public.chat_rooms for select
  using (auth.uid() = buyer_id or auth.uid() = seller_id);

drop policy if exists "chat_rooms_insert_buyer" on public.chat_rooms;
create policy "chat_rooms_insert_buyer"
  on public.chat_rooms for insert
  with check (auth.uid() = buyer_id);

-- MESSAGES: Hanya peserta ruang chat terkait yang boleh membaca & mengirim pesan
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

-- WISHLISTS: Hanya pemilik akun yang boleh kelola wishlist-nya sendiri
drop policy if exists "wishlists_select_own" on public.wishlists;
create policy "wishlists_select_own"
  on public.wishlists for select
  using (auth.uid() = user_id);

drop policy if exists "wishlists_insert_own" on public.wishlists;
create policy "wishlists_insert_own"
  on public.wishlists for insert
  with check (auth.uid() = user_id);

drop policy if exists "wishlists_delete_own" on public.wishlists;
create policy "wishlists_delete_own"
  on public.wishlists for delete
  using (auth.uid() = user_id);

-- ============================================================================
-- STORAGE BUCKET: pet-images (Publik baca, pemilik unggah/ubah/hapus di foldernya)
-- ============================================================================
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
