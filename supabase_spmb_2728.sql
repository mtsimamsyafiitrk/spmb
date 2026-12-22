-- Database SPMB 2027/2028, menumpang di project Supabase formujiantahfidzquran.
-- Tidak menyentuh tabel ujian tahfidz. Aman dijalankan ulang; tidak menghapus data.
-- Akun baru dibuat di Authentication > Users, lalu didaftarkan lewat perintah di akhir berkas.
BEGIN;

-- ── Tabel ──────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.peserta (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  nama       text NOT NULL,
  tingkatan  text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (nama, tingkatan)
);

-- peserta_id tanpa CASCADE: peserta yang sudah diwawancarai tidak bisa terhapus tanpa sengaja
CREATE TABLE IF NOT EXISTS public.wawancara_santri (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  peserta_id        uuid NOT NULL UNIQUE REFERENCES public.peserta(id),
  jenis_test        text,
  umur              integer,
  tanggal_lahir     date,
  asal_sekolah      text,
  baca_quran        text,
  hafalan           text,
  detail_hafalan    text,
  pengarah          text,
  pengarah_lain     text,
  kesiapan          text,
  hobi              text,
  cita_cita         text,
  kesehatan         text,
  alergi            text,
  trauma            text,
  catatan_wawancara text,
  halaqah           text,
  keputusan         text NOT NULL DEFAULT 'Menunggu',
  nama_petugas      text,
  petugas_id        uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  tanggal_wawancara date,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.wawancara_ortu (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  peserta_id         uuid NOT NULL UNIQUE REFERENCES public.peserta(id),
  jenis_test         text,
  nama_ortu          text NOT NULL,
  hubungan_ortu      text,
  no_hp_ortu         text,
  alamat_ortu        text,
  sumber_info        text,
  sumber_info_lain   text,
  pengarah_ortu      text,
  siap_keputusan     text,
  kerjasama_sanksi   text,
  catatan_pendidikan text,
  pembayaran_pangkal text,
  spp                integer,
  uang_pangkal       integer,
  uang_buku          text,
  kesehatan_anak     text,
  alergi_anak        text,
  trauma_anak        text,
  catatan_pembiayaan text,
  nama_petugas       text,
  petugas_id         uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  tanggal_wawancara  date,
  status_persetujuan text NOT NULL DEFAULT 'Menunggu',
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now()
);

-- ── Daftar staf: hanya akun di sini yang bisa membaca data ─────────
CREATE SCHEMA IF NOT EXISTS privat;  -- tidak dibuka lewat API
CREATE TABLE IF NOT EXISTS privat.staf (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  peran   text NOT NULL CHECK (peran IN ('admin', 'petugas'))
);

CREATE OR REPLACE FUNCTION privat.peran() RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$ SELECT peran FROM privat.staf WHERE user_id = (SELECT auth.uid()) $$;

REVOKE ALL ON FUNCTION privat.peran() FROM PUBLIC;
GRANT USAGE ON SCHEMA privat TO authenticated;
GRANT EXECUTE ON FUNCTION privat.peran() TO authenticated;

-- ── Aturan akses, waktu ubah, dan sinkron langsung ─────────────────
CREATE OR REPLACE FUNCTION public.set_updated_at() RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$ BEGIN NEW.updated_at := now(); RETURN NEW; END $$;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['peserta', 'wawancara_santri', 'wawancara_ortu'] LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('REVOKE ALL ON public.%I FROM anon, authenticated', t);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON public.%I TO authenticated', t);

    EXECUTE format('DROP POLICY IF EXISTS staf_baca ON public.%I', t);
    EXECUTE format('CREATE POLICY staf_baca ON public.%I FOR SELECT TO authenticated USING ((SELECT privat.peran()) IS NOT NULL)', t);
    EXECUTE format('DROP POLICY IF EXISTS admin_kelola ON public.%I', t);
    EXECUTE format('CREATE POLICY admin_kelola ON public.%I FOR ALL TO authenticated USING ((SELECT privat.peran()) = ''admin'') WITH CHECK ((SELECT privat.peran()) = ''admin'')', t);

    -- Petugas menambah wawancara baru, tidak bisa menimpa yang sudah ada
    IF t <> 'peserta' THEN
      EXECUTE format('DROP POLICY IF EXISTS petugas_tambah ON public.%I', t);
      EXECUTE format('CREATE POLICY petugas_tambah ON public.%I FOR INSERT TO authenticated WITH CHECK ((SELECT privat.peran()) = ''petugas'' AND petugas_id = (SELECT auth.uid()))', t);
    END IF;

    EXECUTE format('CREATE OR REPLACE TRIGGER waktu_ubah BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.set_updated_at()', t);

    IF NOT EXISTS (SELECT 1 FROM pg_publication_tables WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = t) THEN
      EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', t);
    END IF;
  END LOOP;
END $$;

COMMIT;

-- ── Mendaftarkan akun SPMB ─────────────────────────────────────────
-- Isi email yang sudah dibuat, hapus tanda komentar, lalu jalankan.
-- Sama dengan aturan di aplikasi: email yang memuat "admin" menjadi admin.
--
-- INSERT INTO privat.staf (user_id, peran)
-- SELECT id, CASE WHEN email ILIKE '%admin%' THEN 'admin' ELSE 'petugas' END
-- FROM auth.users WHERE email IN ('email1@contoh.id', 'email2@contoh.id')
-- ON CONFLICT (user_id) DO NOTHING;
