# Inpine Inventory — Owner Login Edition

Aplikasi inventory coffee shop dengan dua lokasi stok: Gudang dan Cafe. Menggunakan Supabase Auth + PostgreSQL. Hanya satu akun Owner yang diizinkan.

## Fitur
- Login Owner dengan email dan password.
- Dashboard stok gudang/cafe dan peringatan stok minimum.
- Data bahan baku.
- Transfer langsung Gudang → Cafe dengan validasi stok dan transaksi database atomik.
- Barang masuk ke Gudang atau Cafe.
- Pemakaian dan waste dari stok Cafe.
- Riwayat transaksi dan export CSV/JSON.
- Data online tersinkron selama perangkat terhubung internet.

## A. Siapkan Supabase
1. Buat project di https://supabase.com dan pilih region Singapore.
2. Buka **Authentication → Users → Add user → Create new user**. Masukkan email dan password Owner. Jangan aktifkan public sign-ups.
3. Buka **Authentication → Settings / Sign In** lalu pastikan **Allow new users to sign up** dimatikan (label bisa berbeda pada tampilan dashboard).
4. Buka **SQL Editor → New query**.
5. Buka `supabase-schema.sql`, ganti kedua teks `GANTI_DENGAN_EMAIL_OWNER` dengan email akun Owner (pakai huruf kecil), lalu jalankan seluruh SQL.
6. Buka **Project Settings → API Keys**. Salin Project URL dan **Publishable key** (`sb_publishable_...`). Jangan gunakan `secret` atau `service_role` key.

## B. Konfigurasi aplikasi
1. Buka `config.js`.
2. Ganti `PASTE_SUPABASE_PROJECT_URL_HERE` dengan Project URL.
3. Ganti `PASTE_SUPABASE_PUBLISHABLE_KEY_HERE` dengan Publishable key.
4. Simpan file. Jangan pernah menaruh database password, secret key, atau service_role key di frontend.

## C. Jalankan lokal
Karena aplikasi memakai JavaScript module, jangan membuka index.html langsung melalui file://. Jalankan server lokal, misalnya:

```bash
python3 -m http.server 8000
```

Lalu buka http://localhost:8000.

## D. Publish ke GitHub Pages
1. Buat repository GitHub bernama `inp​​ine-inventory`.
2. Upload seluruh isi folder ini ke root repository: `index.html`, `style.css`, `app.js`, `config.js`, `supabase-schema.sql`, dan `README.md`.
3. Buka **Settings → Pages**.
4. Pilih **Deploy from a branch**, branch `main`, folder `/ (root)`, lalu Save.
5. Tunggu deployment dan buka URL yang diberikan GitHub Pages.

## Keamanan penting
- Jangan aktifkan pendaftaran akun publik.
- SQL policy membatasi akses tabel hanya untuk email Owner yang ditulis di `supabase-schema.sql`.
- Frontend hanya memakai Project URL dan Publishable key. Keamanan data ditegakkan oleh RLS di database.
- Jika email Owner berubah, perbarui policy RLS agar sesuai.
- Karena hanya satu akun Owner, jangan bagikan password akun.

## Catatan
Aplikasi membutuhkan koneksi internet untuk login dan membaca/menulis database. Jangan masukkan data operasional penting sebelum menguji login, transfer, barang masuk, pemakaian, dan export.
