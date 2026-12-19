-- ============================================================================
-- PetMe Migration 004: Backend Hard-Rule Validasi Satwa Dilindungi (T09)
-- Menegakkan pemblokiran satwa dilindungi pada tabel public.pets untuk
-- operasi INSERT dan UPDATE (termasuk direct API request).
-- Aman dijalankan ulang (idempoten).
-- ============================================================================

create or replace function public.normalize_wildlife_text(input text)
returns text
language sql
immutable
as $$
  select trim(
    regexp_replace(
      regexp_replace(lower(coalesce(input, '')), '[^a-z0-9\s]', ' ', 'g'),
      '\s+',
      ' ',
      'g'
    )
  );
$$;

create or replace function public.validate_protected_wildlife()
returns trigger
language plpgsql
as $$
declare
  v_name_norm text := public.normalize_wildlife_text(new.name);
  v_breed_norm text := public.normalize_wildlife_text(new.breed);
  v_terms text[] := array[
    'kukang',
    'owa',
    'orangutan',
    'orang utan',
    'elang',
    'trenggiling',
    'penyu',
    'komodo',
    'kasuari',
    'cenderawasih',
    'cendrawasih',
    'tarsius'
  ];
  v_term text;
  v_pattern text;
begin
  foreach v_term in array v_terms loop
    v_pattern := '\m' || v_term || '\M';

    if v_name_norm <> '' and v_name_norm ~ v_pattern then
      raise exception 'Nama hewan mengandung kata terlarang "%" (satwa dilindungi).', v_term
        using errcode = 'P0001';
    end if;

    if v_breed_norm <> '' and v_breed_norm ~ v_pattern then
      raise exception 'Ras / Breed mengandung kata terlarang "%" (satwa dilindungi).', v_term
        using errcode = 'P0001';
    end if;
  end loop;

  return new;
end;
$$;

drop trigger if exists trg_validate_protected_wildlife on public.pets;
create trigger trg_validate_protected_wildlife
  before insert or update on public.pets
  for each row
  execute function public.validate_protected_wildlife();
