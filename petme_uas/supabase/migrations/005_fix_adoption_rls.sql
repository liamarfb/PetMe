-- ============================================================================
-- PetMe Migration 005: Perbaikan Keamanan RLS & Transisi Status adoption_requests
-- Menutup celah keamanan di mana adopter_id dapat melakukan UPDATE status
-- pengajuan adopsinya sendiri, serta memvalidasi owner_id saat INSERT dan
-- menjaga transisi status agar hanya pending -> approved/rejected.
-- Aman dijalankan ulang (idempoten).
-- ============================================================================

-- 1. HAPUS POLICY UPDATE LAMA YANG TERLALU LUAS (MENGIZINKAN ADOPTER UPDATE)
drop policy if exists "adoption_update_participants" on public.adoption_requests;
drop policy if exists "adoption_update_owner_only" on public.adoption_requests;

-- 2. BUAT POLICY UPDATE BARU: HANYA OWNER ASLI DARI PET TERKAIT YANG BOLEH UPDATE
create policy "adoption_update_owner_only"
  on public.adoption_requests for update
  to authenticated
  using (
    auth.uid() = owner_id
    and exists (
      select 1
      from public.pets p
      where p.id = adoption_requests.pet_id
        and p.owner_id = auth.uid()
    )
  )
  with check (
    auth.uid() = owner_id
    and exists (
      select 1
      from public.pets p
      where p.id = adoption_requests.pet_id
        and p.owner_id = auth.uid()
    )
  );

-- 3. PERKETAT POLICY INSERT: VERIFIKASI owner_id COCOK DENGAN PEMILIK pet_id
--    DAN STATUS AWAL WAJIB 'pending' (CEGAH BUYER INSERT LANGSUNG 'approved')
drop policy if exists "adoption_insert_adopter" on public.adoption_requests;
create policy "adoption_insert_adopter"
  on public.adoption_requests for insert
  to authenticated
  with check (
    auth.uid() = adopter_id
    and status = 'pending'
    and exists (
      select 1
      from public.pets p
      where p.id = adoption_requests.pet_id
        and p.owner_id = adoption_requests.owner_id
        and p.owner_id <> auth.uid()
    )
  );

-- 4. BATASI PRIVILEGE UPDATE HANYA PADA KOLOM YANG DIPERLUKAN APLIKASI
--    (AdoptionService.approveRequest & rejectRequest hanya mengubah status & updated_at)
revoke update on table public.adoption_requests from authenticated;
grant update (status, updated_at) on table public.adoption_requests to authenticated;

-- 5. TRIGGER PENJAGA TRANSISI STATUS: HANYA pending -> approved / rejected
create or replace function public.guard_adoption_request_transition()
returns trigger
language plpgsql
as $$
begin
  if old.status <> 'pending' then
    raise exception 'Pengajuan adopsi yang sudah berstatus "%" tidak dapat diubah kembali.', old.status
      using errcode = 'P0001';
  end if;

  if new.status not in ('approved', 'rejected') then
    raise exception 'Status pengajuan adopsi hanya dapat diubah menjadi approved atau rejected.'
      using errcode = 'P0001';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_guard_adoption_request_transition on public.adoption_requests;
create trigger trg_guard_adoption_request_transition
  before update on public.adoption_requests
  for each row
  execute function public.guard_adoption_request_transition();
