-- ============================================================================
-- PetMe Migration 003: Supabase Realtime (Chat) & RPC Functions Rekber
-- Mendukung Task T12 (Realtime Chat) dan T13–T16 (Checkout, Rekber, Komplain,
-- serta Auto-Release 2 x 24 jam).
-- Aman dijalankan ulang (idempoten).
-- ============================================================================

-- ============================================================================
-- 1. AKTIFKAN SUPABASE REALTIME UNTUK TABEL CHAT
-- ============================================================================
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'messages'
    ) then
      alter publication supabase_realtime add table public.messages;
    end if;

    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'chat_rooms'
    ) then
      alter publication supabase_realtime add table public.chat_rooms;
    end if;
  end if;
end $$;

-- ============================================================================
-- 2. INDEX PERFORMA UNTUK CHAT & TRANSAKSI REKBER
-- ============================================================================
create index if not exists idx_chat_rooms_buyer_id on public.chat_rooms(buyer_id);
create index if not exists idx_chat_rooms_seller_id on public.chat_rooms(seller_id);
create index if not exists idx_messages_room_created on public.messages(room_id, created_at);
create index if not exists idx_transactions_buyer_id on public.transactions(buyer_id);
create index if not exists idx_transactions_seller_id on public.transactions(seller_id);
create index if not exists idx_transactions_auto_release
  on public.transactions(auto_release_at)
  where status = 'delivered';

-- ============================================================================
-- 3. KETATKAN KEAMANAN TRANSAKSI: PERUBAHAN STATUS HANYA VIA RPC BACKEND
-- Mencegah klien mengubah status transaksi/Rekber secara langsung via REST API.
-- ============================================================================
drop policy if exists "transactions_insert_buyer" on public.transactions;
drop policy if exists "transactions_update_participants" on public.transactions;
revoke insert, update on table public.transactions from authenticated;
grant select on table public.transactions to authenticated;

-- ============================================================================
-- 4. RPC CHAT (T12): BUAT ATAU AMBIL RUANG OBROLAN PER HEWAN
-- ============================================================================
create or replace function public.get_or_create_chat_room(
  p_pet_id uuid
)
returns public.chat_rooms
language plpgsql
security definer
set search_path = public
as $$
declare
  v_buyer_id uuid := auth.uid();
  v_pet public.pets;
  v_room public.chat_rooms;
begin
  if v_buyer_id is null then
    raise exception 'Anda harus login untuk memulai obrolan.';
  end if;

  select * into v_pet
  from public.pets
  where id = p_pet_id;

  if not found then
    raise exception 'Data hewan tidak ditemukan.';
  end if;

  if v_pet.owner_id = v_buyer_id then
    raise exception 'Anda tidak dapat memulai obrolan dengan hewan milik Anda sendiri.';
  end if;

  insert into public.chat_rooms (pet_id, buyer_id, seller_id)
  values (p_pet_id, v_buyer_id, v_pet.owner_id)
  on conflict (pet_id, buyer_id, seller_id) do nothing;

  select * into v_room
  from public.chat_rooms
  where pet_id = p_pet_id
    and buyer_id = v_buyer_id
    and seller_id = v_pet.owner_id;

  return v_room;
end;
$$;

-- ============================================================================
-- 5. RPC REKBER (T13): SIMULASI KONFIRMASI BAYAR -> escrow_held & pets.reserved
-- ============================================================================
create or replace function public.create_escrow_transaction(
  p_pet_id uuid,
  p_payment_method text,
  p_adoption_request_id uuid default null
)
returns public.transactions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_buyer_id uuid := auth.uid();
  v_method text := trim(coalesce(p_payment_method, ''));
  v_pet public.pets;
  v_req public.adoption_requests;
  v_tx public.transactions;
begin
  if v_buyer_id is null then
    raise exception 'Anda harus login untuk melakukan transaksi.';
  end if;

  if v_method = '' then
    raise exception 'Metode pembayaran wajib dipilih.';
  end if;

  -- Lock baris hewan agar tidak bisa dibeli bersamaan oleh dua pembeli.
  select * into v_pet
  from public.pets
  where id = p_pet_id
  for update;

  if not found then
    raise exception 'Hewan tidak ditemukan.';
  end if;

  if v_pet.owner_id = v_buyer_id then
    raise exception 'Anda tidak dapat membeli hewan milik Anda sendiri.';
  end if;

  if v_pet.status <> 'available' then
    raise exception 'Hewan ini sudah tidak tersedia untuk ditransaksikan (status: %).', v_pet.status;
  end if;

  if p_adoption_request_id is not null then
    select * into v_req
    from public.adoption_requests
    where id = p_adoption_request_id;

    if not found or v_req.pet_id <> p_pet_id or v_req.adopter_id <> v_buyer_id then
      raise exception 'Pengajuan adopsi tidak valid.';
    end if;

    if v_req.status <> 'approved' then
      raise exception 'Pengajuan adopsi belum disetujui oleh pemilik hewan.';
    end if;
  end if;

  update public.pets
  set status = 'reserved',
      updated_at = now()
  where id = p_pet_id;

  insert into public.transactions (
    pet_id,
    buyer_id,
    seller_id,
    adoption_request_id,
    amount,
    payment_method,
    status
  )
  values (
    p_pet_id,
    v_buyer_id,
    v_pet.owner_id,
    p_adoption_request_id,
    v_pet.price,
    v_method,
    'escrow_held'
  )
  returning * into v_tx;

  return v_tx;
end;
$$;

-- ============================================================================
-- 6. RPC REKBER (T14): SELLER TANDAI DIKIRIM -> delivered + auto_release_at 48j
-- ============================================================================
create or replace function public.mark_transaction_delivered(
  p_transaction_id uuid
)
returns public.transactions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_tx public.transactions;
begin
  if v_user_id is null then
    raise exception 'Anda harus login terlebih dahulu.';
  end if;

  select * into v_tx
  from public.transactions
  where id = p_transaction_id
  for update;

  if not found then
    raise exception 'Transaksi tidak ditemukan.';
  end if;

  if v_tx.seller_id <> v_user_id then
    raise exception 'Hanya penjual yang dapat menandai hewan sudah dikirim.';
  end if;

  if v_tx.status <> 'escrow_held' then
    raise exception 'Transaksi hanya dapat ditandai dikirim saat berstatus escrow_held.';
  end if;

  update public.transactions
  set status = 'delivered',
      delivered_at = now(),
      auto_release_at = now() + interval '48 hours',
      updated_at = now()
  where id = p_transaction_id
  returning * into v_tx;

  return v_tx;
end;
$$;

-- ============================================================================
-- 7. RPC REKBER (T14): BUYER KONFIRMASI TERIMA -> completed + CAIRKAN SALDO
-- ============================================================================
create or replace function public.confirm_transaction_received(
  p_transaction_id uuid
)
returns public.transactions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_tx public.transactions;
  v_pet_listing_type text;
begin
  if v_user_id is null then
    raise exception 'Anda harus login terlebih dahulu.';
  end if;

  select * into v_tx
  from public.transactions
  where id = p_transaction_id
  for update;

  if not found then
    raise exception 'Transaksi tidak ditemukan.';
  end if;

  if v_tx.buyer_id <> v_user_id then
    raise exception 'Hanya pembeli yang dapat mengonfirmasi penerimaan hewan.';
  end if;

  if v_tx.status <> 'delivered' then
    raise exception 'Konfirmasi penerimaan hanya dapat dilakukan saat transaksi berstatus delivered.';
  end if;

  update public.transactions
  set status = 'completed',
      updated_at = now()
  where id = p_transaction_id
  returning * into v_tx;

  select listing_type into v_pet_listing_type
  from public.pets
  where id = v_tx.pet_id;

  update public.pets
  set status = case when v_pet_listing_type = 'adoption' then 'adopted' else 'sold' end,
      updated_at = now()
  where id = v_tx.pet_id;

  -- Pencairan dana Rekber ke wallet_balance penjual (hanya bisa oleh SECURITY DEFINER).
  update public.profiles
  set wallet_balance = wallet_balance + v_tx.amount,
      updated_at = now()
  where id = v_tx.seller_id;

  return v_tx;
end;
$$;

-- ============================================================================
-- 8. RPC REKBER (T15): BUYER AJUKAN KOMPLAIN -> disputed (BEKUKAN DANA)
-- ============================================================================
create or replace function public.dispute_transaction(
  p_transaction_id uuid,
  p_reason text
)
returns public.transactions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_reason text := trim(coalesce(p_reason, ''));
  v_tx public.transactions;
begin
  if v_user_id is null then
    raise exception 'Anda harus login terlebih dahulu.';
  end if;

  if v_reason = '' then
    raise exception 'Alasan komplain tidak boleh kosong.';
  end if;

  select * into v_tx
  from public.transactions
  where id = p_transaction_id
  for update;

  if not found then
    raise exception 'Transaksi tidak ditemukan.';
  end if;

  if v_tx.buyer_id <> v_user_id then
    raise exception 'Hanya pembeli yang dapat mengajukan komplain.';
  end if;

  if v_tx.status <> 'delivered' then
    raise exception 'Komplain hanya dapat diajukan saat transaksi berstatus delivered.';
  end if;

  if v_tx.auto_release_at is not null and now() >= v_tx.auto_release_at then
    raise exception 'Batas waktu komplain 2 x 24 jam telah berakhir.';
  end if;

  update public.transactions
  set status = 'disputed',
      complaint_reason = v_reason,
      updated_at = now()
  where id = p_transaction_id
  returning * into v_tx;

  return v_tx;
end;
$$;

-- ============================================================================
-- 9. RPC REKBER (T16): AUTO-SELESAI 2 x 24 JAM & PENCAIRAN DANA OTOMATIS
-- Memproses transaksi milik user yang sudah melewati auto_release_at.
-- ============================================================================
create or replace function public.release_expired_escrow_transactions()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_tx record;
  v_pet_listing_type text;
  v_released_count integer := 0;
begin
  if v_user_id is null then
    raise exception 'Anda harus login terlebih dahulu.';
  end if;

  for v_tx in
    select *
    from public.transactions
    where status = 'delivered'
      and auto_release_at is not null
      and auto_release_at <= now()
      and (buyer_id = v_user_id or seller_id = v_user_id)
    for update skip locked
  loop
    update public.transactions
    set status = 'completed',
        updated_at = now()
    where id = v_tx.id;

    select listing_type into v_pet_listing_type
    from public.pets
    where id = v_tx.pet_id;

    update public.pets
    set status = case when v_pet_listing_type = 'adoption' then 'adopted' else 'sold' end,
        updated_at = now()
    where id = v_tx.pet_id;

    update public.profiles
    set wallet_balance = wallet_balance + v_tx.amount,
        updated_at = now()
    where id = v_tx.seller_id;

    v_released_count := v_released_count + 1;
  end loop;

  return v_released_count;
end;
$$;

-- ============================================================================
-- 10. GRANT EXECUTE HANYA UNTUK PENGGUNA TERAUTENTIKASI
-- ============================================================================
revoke all on function public.get_or_create_chat_room(uuid) from public;
revoke all on function public.create_escrow_transaction(uuid, text, uuid) from public;
revoke all on function public.mark_transaction_delivered(uuid) from public;
revoke all on function public.confirm_transaction_received(uuid) from public;
revoke all on function public.dispute_transaction(uuid, text) from public;
revoke all on function public.release_expired_escrow_transactions() from public;

grant execute on function public.get_or_create_chat_room(uuid) to authenticated;
grant execute on function public.create_escrow_transaction(uuid, text, uuid) to authenticated;
grant execute on function public.mark_transaction_delivered(uuid) to authenticated;
grant execute on function public.confirm_transaction_received(uuid) to authenticated;
grant execute on function public.dispute_transaction(uuid, text) to authenticated;
grant execute on function public.release_expired_escrow_transactions() to authenticated;
