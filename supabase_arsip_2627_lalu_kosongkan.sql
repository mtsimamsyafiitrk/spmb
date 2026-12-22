-- Menyalin seluruh data SPMB 2026/2027 ke skema arsip_2627, lalu mengosongkan tabel utama.
-- Jalankan SEKALI di Supabase SQL Editor, setelah versi 2027/2028 aktif dan saat tidak ada wawancara.
-- Bila ada langkah yang gagal, semuanya dibatalkan. Dijalankan dua kali pun aman:
-- arsip sudah ada, jadi skrip berhenti sebelum menghapus apa pun.
BEGIN;

LOCK TABLE peserta, wawancara_santri, wawancara_ortu IN ACCESS EXCLUSIVE MODE;

CREATE SCHEMA arsip_2627;  -- tidak dibuka lewat API, hanya terlihat dari dashboard Supabase
CREATE TABLE arsip_2627.peserta          AS SELECT * FROM public.peserta;
CREATE TABLE arsip_2627.wawancara_santri AS SELECT * FROM public.wawancara_santri;
CREATE TABLE arsip_2627.wawancara_ortu   AS SELECT * FROM public.wawancara_ortu;

DELETE FROM public.wawancara_santri;
DELETE FROM public.wawancara_ortu;
DELETE FROM public.peserta;

COMMIT;

-- Hasil: jumlah arsip harus sesuai data lama, sisa harus 0
SELECT 'peserta' AS tabel, (SELECT count(*) FROM arsip_2627.peserta) AS arsip, (SELECT count(*) FROM public.peserta) AS sisa
UNION ALL SELECT 'wawancara_santri', (SELECT count(*) FROM arsip_2627.wawancara_santri), (SELECT count(*) FROM public.wawancara_santri)
UNION ALL SELECT 'wawancara_ortu', (SELECT count(*) FROM arsip_2627.wawancara_ortu), (SELECT count(*) FROM public.wawancara_ortu);
