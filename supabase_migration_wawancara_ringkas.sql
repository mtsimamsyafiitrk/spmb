-- Form wawancara ringkas. Jalankan di Supabase SQL Editor SEBELUM index.html baru dipakai.
-- Aman dijalankan ulang; tidak menghapus data atau kolom lama.
BEGIN;

ALTER TABLE wawancara_santri
  ADD COLUMN IF NOT EXISTS hobi      text,
  ADD COLUMN IF NOT EXISTS cita_cita text,
  ADD COLUMN IF NOT EXISTS kesehatan text,
  ADD COLUMN IF NOT EXISTS alergi    text,
  ADD COLUMN IF NOT EXISTS trauma    text;

-- Pertanyaan ini tidak lagi ditanyakan, jadi boleh kosong
ALTER TABLE wawancara_santri
  ALTER COLUMN umur         DROP NOT NULL,
  ALTER COLUMN asal_sekolah DROP NOT NULL,
  ALTER COLUMN pengarah     DROP NOT NULL,
  ALTER COLUMN kesiapan     DROP NOT NULL;

ALTER TABLE wawancara_ortu
  ADD COLUMN IF NOT EXISTS kesehatan_anak text,
  ADD COLUMN IF NOT EXISTS alergi_anak    text,
  ADD COLUMN IF NOT EXISTS trauma_anak    text,
  ADD COLUMN IF NOT EXISTS uang_pangkal   integer,  -- kosong = kesepakatan lama Rp5.000.000
  ADD COLUMN IF NOT EXISTS uang_buku      text;

ALTER TABLE wawancara_ortu
  ALTER COLUMN sumber_info    DROP NOT NULL,
  ALTER COLUMN pengarah_ortu  DROP NOT NULL,
  ALTER COLUMN siap_keputusan DROP NOT NULL;

-- Lepas CHECK lama pada kolom spp (bila ada) supaya Rp1.200.000 bisa disimpan
DO $$
DECLARE c record;
BEGIN
  FOR c IN
    SELECT con.conname
    FROM pg_constraint con
    JOIN pg_attribute a ON a.attrelid = con.conrelid AND con.conkey = ARRAY[a.attnum]
    WHERE con.conrelid = 'wawancara_ortu'::regclass AND con.contype = 'c' AND a.attname = 'spp'
  LOOP
    EXECUTE format('ALTER TABLE wawancara_ortu DROP CONSTRAINT %I', c.conname);
  END LOOP;
END $$;

COMMIT;
