-- ============================================================================
-- PetMe Initial Database Migration (001_init.sql)
-- 7 Tabel + Trigger Auto-Create Profile + Row Level Security (RLS)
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
  image_urls text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 3. TABEL ADOPTION_REQUESTS
create table if not exists public.adoption_requests (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  adopter_id uuid not null references public.profiles(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  questionnaire jsonb not null default '{}'::jsonb,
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
  auto_complete_at timestamptz,
  complaint_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 5. TABEL CHAT_ROOMS
create table if not exists public.chat_rooms (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  buyer_id uuid not null references public.profiles(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (pet_id, buyer_id, owner_id)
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
-- TRIGGER: AUTO-CREATE PROFILE SAAT REGISTER DI SUPABASE AUTH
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
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- ============================================================================
-- AKTIFKAN ROW LEVEL SECURITY (RLS) UNTUK SEMUA TABEL
-- ============================================================================
alter table public.profiles enable row level security;
alter table public.pets enable row level security;
alter table public.adoption_requests enable row level security;
alter table public.transactions enable row level security;
alter table public.chat_rooms enable row level security;
alter table public.messages enable row level security;
alter table public.wishlists enable row level security;

-- ============================================================================
-- RLS POLICIES
-- ============================================================================

-- PROFILES: Hanya pemilik akun yang bisa membaca & mengubah profilnya sendiri
create policy "profiles_select_own"
  on public.profiles for select
  using (auth.uid() = id);

create policy "profiles_update_own"
  on public.profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- PETS: Semua orang (termasuk Guest) bisa melihat katalog; hanya pemilik yang boleh CRUD
create policy "pets_select_all"
  on public.pets for select
  using (true);

create policy "pets_insert_own"
  on public.pets for insert
  with check (auth.uid() = owner_id);

create policy "pets_update_own"
  on public.pets for update
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

create policy "pets_delete_own"
  on public.pets for delete
  using (auth.uid() = owner_id);

-- ADOPTION_REQUESTS: Hanya pengaju & pemilik hewan yang boleh akses
create policy "adoption_select_participants"
  on public.adoption_requests for select
  using (auth.uid() = adopter_id or auth.uid() = owner_id);

create policy "adoption_insert_adopter"
  on public.adoption_requests for insert
  with check (auth.uid() = adopter_id);

create policy "adoption_update_participants"
  on public.adoption_requests for update
  using (auth.uid() = owner_id or auth.uid() = adopter_id)
  with check (auth.uid() = owner_id or auth.uid() = adopter_id);

-- TRANSACTIONS: Hanya pembeli & penjual yang boleh akses transaksi miliknya
create policy "transactions_select_participants"
  on public.transactions for select
  using (auth.uid() = buyer_id or auth.uid() = seller_id);

create policy "transactions_insert_buyer"
  on public.transactions for insert
  with check (auth.uid() = buyer_id);

create policy "transactions_update_participants"
  on public.transactions for update
  using (auth.uid() = buyer_id or auth.uid() = seller_id)
  with check (auth.uid() = buyer_id or auth.uid() = seller_id);

-- CHAT_ROOMS: Hanya peserta chat yang boleh membaca/membuat ruang chat
create policy "chat_rooms_select_participants"
  on public.chat_rooms for select
  using (auth.uid() = buyer_id or auth.uid() = owner_id);

create policy "chat_rooms_insert_buyer"
  on public.chat_rooms for insert
  with check (auth.uid() = buyer_id);

-- MESSAGES: Hanya peserta ruang chat terkait yang boleh membaca & mengirim pesan
create policy "messages_select_participants"
  on public.messages for select
  using (
    exists (
      select 1 from public.chat_rooms r
      where r.id = messages.room_id
        and (auth.uid() = r.buyer_id or auth.uid() = r.owner_id)
    )
  );

create policy "messages_insert_participants"
  on public.messages for insert
  with check (
    auth.uid() = sender_id
    and exists (
      select 1 from public.chat_rooms r
      where r.id = messages.room_id
        and (auth.uid() = r.buyer_id or auth.uid() = r.owner_id)
    )
  );

-- WISHLISTS: Hanya pemilik akun yang boleh kelola wishlist-nya sendiri
create policy "wishlists_select_own"
  on public.wishlists for select
  using (auth.uid() = user_id);

create policy "wishlists_insert_own"
  on public.wishlists for insert
  with check (auth.uid() = user_id);

create policy "wishlists_delete_own"
  on public.wishlists for delete
  using (auth.uid() = user_id);