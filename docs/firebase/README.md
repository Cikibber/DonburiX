# Integrasi Firebase — catatan perubahan (v1.1)

Dokumen ini mencatat semua perubahan yang menghubungkan DonburiX dengan
backend Firebase milik sales tracker (`ricebowltracker`). Tujuannya agar
pemilik toko bisa melacak apa yang diubah, di mana, dan kenapa.

## Ringkasan

| Mode build (`APP_ENV`) | Backend | Dipakai untuk |
|---|---|---|
| `demo` | Tidak ada (data lokal di perangkat) | GitHub Pages publik, APK CI, tugas kuliah |
| `staging` | Firebase `donburix-staging` | Uji coba di ponsel dan `/DonburiX/staging/` |
| `production` | Firebase `ricebowltracker` (produksi) | Pesanan asli, satu database dengan sales tracker |

- Pelanggan masuk dengan **akun Google**.
- Nomor pesanan DonburiX tetap seri sendiri: `DX-YYYYMMDD-NNN`. Tanggalnya
  memakai tanggal WIB.
- `scripts/build-web.sh` menolak build tanpa `APP_ENV`, agar tidak ada build yang
  tanpa sengaja tersambung ke data penjualan asli.
- Situs publik GitHub Pages **sengaja** dibangun dengan `APP_ENV=demo`, agar
  pengunjung situs tugas tidak bisa membuat pesanan asli.

## 1. Temuan keamanan kritis di produksi (sudah diperbaiki, 11 Des 2026)

- **Masalah:** aturan Firestore produksi memakai `isAdmin() = request.auth != null`,
  padahal pendaftaran email/kata sandi terbuka untuk umum. Artinya siapa pun
  bisa mendaftar lalu membaca, mengubah, atau menghapus semua pesanan dan
  data penjualan.
- **Perbaikan:**
  1. Backup penuh dibuat lebih dulu:
     `C:\ricebowltracker-backups\firestore-2026-12-11.json` (495 orders,
     151 publicOrderLookups, 22 orderCounters, 3 menu) dan
     `auth-2026-12-11.json` (5 pengguna).
  2. Admin sekarang memakai daftar izin: dokumen `admins/{uid}`. Akun pemilik
     sudah ditambahkan dengan `role: owner`.
  3. Aturan baru sudah di-deploy ke produksi dan diuji langsung:
     - akun buatan baru: ditolak (403) membaca `orders` dan `orderCounters`
     - pengunjung anonim: ditolak membaca `orders`
     - `menu`: tetap bisa dibaca publik
     - akun uji sudah dihapus
- **Kode:** repo `ricebowltracker`, branch `security/admin-allowlist`, PR #1
  (belum di-merge, menunggu persetujuan pemilik).

## 2. Proyek staging `donburix-staging`

- Firestore di region `asia-southeast2`, sama dengan produksi.
- Aturan DonburiX versi terbaru (lihat bagian 4) dan index sudah di-deploy.
- 9 bahan sudah di-seed:
  `node scripts/firebase-admin.cjs seed-ingredients donburix-staging`.

## 3. Aplikasi Firebase yang terdaftar

| Proyek | Platform | App ID |
|---|---|---|
| donburix-staging | Android | `1:740929895699:android:ace66fbf33d597b45d6ee6` |
| donburix-staging | Web | `1:740929895699:web:4167d21eddbc071b5d6ee6` |
| ricebowltracker | Android | `1:484611207443:android:bc9842f190347a019beae6` |
| ricebowltracker | Web | `1:484611207443:web:c352a1dc89cba35e9beae6` |

- SHA-1 debug `8F:C4:6C:EA:0E:1C:35:7B:37:D2:21:E1:30:0E:07:9F:06:85:30:25`
  terdaftar di kedua aplikasi Android.
- Konfigurasi ada di `apps/mobile/lib/core/firebase_options.dart`. API key
  Firebase adalah pengenal proyek, bukan rahasia. Akses dibatasi oleh aturan
  Firestore.

## 4. Kontrak aturan Firestore untuk DonburiX

Aturan ada di repo `ricebowltracker` (`firestore.rules`, blok "DonburiX") dan
diuji dengan 29 tes emulator (`tests/donburix.rules.test.mjs`).

- **Siapa yang boleh memesan:** hanya akun yang masuk lewat Google dengan
  email terverifikasi. Akun email/kata sandi dari pendaftaran publik ditolak.
- **Checkout (satu transaksi):**
  1. `donburixCounters/{yyyymmdd}` naik +1. Hari harus hari ini (WIB), maksimal 999 per hari.
  2. `orders/DX-…` dibuat dengan `source: donburix`, `userId`, `stockUse`,
     `paymentStatus: Unpaid`, dan `orderStatus: Pending`.
  3. Stok setiap bahan turun **tepat** sebanyak `stockUse[bahan]`.
- **Batal:** hanya pemilik pesanan, hanya saat masih Pending. Stok kembali
  tepat sebanyak `stockUse`, tidak melebihi `maxStock` (bawaan 500).
- **"Saya Sudah Tiba":** hanya menandai `arrived: true`. Staf dapur yang
  memindahkan pesanan ke Cooking. Pesanan spam yang belum dibayar tidak bisa
  melompati antrean.
- **Membaca pesanan:** pelanggan hanya melihat pesanannya sendiri; admin
  melihat semua.
- **Dapur (KDS):** di mode Firebase, layar dapur hanya terbuka untuk akun
  yang terdaftar di `admins/{uid}`, dan aturan Firestore memakai daftar yang sama. PIN hanya dipakai di mode demo.
- **Pendapatan:** pesanan Cancelled tidak dihitung di grafik dan statistik tracker.
- **Batasan yang diketahui** (paket Spark tidak punya Cloud Functions):
  - `totalAmount` dihitung oleh aplikasi; tracker menampilkannya sebagai belum terverifikasi sampai pembayaran ditandai.
  - Jarak 500 m untuk "Saya Sudah Tiba" diperiksa di ponsel dengan GPS (bukan oleh server).
  - Upgrade: App Check (gratis di Spark), atau Cloud Functions di paket Blaze.

## 5. Perubahan aplikasi Flutter (branch `v1.1_dev`)

| File | Perubahan |
|---|---|
| `lib/core/firebase_options.dart` | Konfigurasi per `APP_ENV` (demo = tanpa Firebase) |
| `lib/main.dart` | Inisialisasi Firebase dan ganti repository/gateway saat Firebase aktif |
| `lib/features/auth/domain/auth_gateway.dart`, `data/firebase_auth_gateway.dart` | Login Google, cek staf `admins/{uid}`, pesan error Bahasa Indonesia |
| `lib/features/auth/state/session_provider.dart` | Sesi mengikuti status login Firebase |
| `lib/features/bowl_builder/data/firestore_bowl_repository.dart` | Pesanan, stok, status, dan batal lewat transaksi Firestore |
| `lib/features/kitchen/presentation/kitchen_screen.dart` | Gerbang staf di mode Firebase; tampilan tiket baru |
| `lib/features/bowl_builder/data/demo_bowl_repository.dart` | "Saya Sudah Tiba" hanya menandai, sama dengan aturan Firestore |
| `scripts/build-web.sh` | CSP dibuka untuk domain Firebase hanya di build staging/produksi |
| `.github/workflows/deploy-web.yml`, `flutter.yml` | Build publik dan APK CI dikunci ke `APP_ENV=demo` |
| `scripts/firebase-admin.cjs` | Alat pemilik: `backup`, `seed-ingredients`, `set-admin`, `remove-admin` |

Tes baru:
- 18 tes repository Firestore
- 5 tes gateway
- 6 tes widget mode Firebase

Total 358 tes lulus. Coverage sekitar 92%.

Perbaikan dari code review:
- Cek staf yang gagal tidak lagi dianggap "bukan staf" untuk seterusnya. Layar dapur kini menampilkan tombol Coba Lagi.
- Batal pesanan mengembalikan tepat `stockUse` yang tersimpan. Pencarian pesanan membedakan "bukan milik Anda" dari gangguan koneksi.
- Logout menunggu Firebase selesai keluar. Jika gagal, muncul pesan.
- CSP mengizinkan `www.gstatic.com` untuk SDK Firebase.
- `seed-ingredients` hanya melewati bahan yang benar-benar sudah ada.

### Pembaruan 17 Des 2026

- Login Google aktif di `donburix-staging` dan `ricebowltracker`.
- Staging memakai satu admin: akun Google pemilik (`role: owner`).
- Titik dapur dipindah ke Universitas Pradita, Gading Serpong
  (`-6.2607, 106.6182`, dari OpenStreetMap), di `lib/features/orders/domain/geofence.dart`.
- "Saya Sudah Tiba" memakai GPS di mode Firebase (`data/device_location.dart`,
  paket `geolocator`). Mode demo tetap memakai lokasi simulasi.

- Semua kategori bowl opsional. Pelanggan memilih minimal satu bahan, paling
  banyak satu per kategori. Ketuk pilihan lagi untuk membatalkannya.
- Tab Dapur hanya tampil untuk akun admin. Mode demo tetap memakai PIN.

## 6. Desain ulang

- Arah desain: warung hangat. Tinta kecap di atas kertas nasi, satu tombol
  cabai per layar, hijau nori untuk sukses, kuning telur untuk menunggu.
- Detail khas: nomor pesanan dan logo bergaya tiket bercap (monospace).
  Kartu dapur memakai garis warna sesuai status.
- Token desain ada di `lib/core/theme.dart`, widget bersama di
  `lib/core/widgets.dart`. Rancangan sumber dari Google Stitch
  tidak disimpan di repo. Foto bahan ditaruh di `assets/food/`; tanpa foto,
  aplikasi menampilkan ikon. Kontrak desain dan bukti
  tampilan (screenshot lama, sebelum desain Stitch) ada di `docs/design/v1.1/`.

## 7. Langkah manual untuk pemilik (Firebase Console)

Langkah ini butuh login pemilik di browser, jadi tidak bisa dilakukan dari skrip.

1. **Aktifkan login Google** di *kedua* proyek (`donburix-staging` dan
   `ricebowltracker`): Authentication → Sign-in method → Google → Enable,
   lalu isi email dukungan.
2. **Domain yang diizinkan** (khusus `donburix-staging`, untuk web staging):
   Authentication → Settings → Authorized domains → tambahkan
   `cikibber.github.io`.
3. **Daftarkan akun staf dapur.** Staf masuk sekali ke aplikasi dengan
   Google. Lalu ambil UID-nya di Authentication → Users, dan jalankan:
   ```
   node scripts/firebase-admin.cjs set-admin donburix-staging <UID> staff
   ```
   Untuk produksi, ganti `donburix-staging` dengan `ricebowltracker`.
4. **Saat siap go-live di produksi:**
   - Merge PR #1 di `ricebowltracker`, lalu deploy aturan DonburiX ke produksi. Koordinasikan dengan sesi tracker.
   - Seed bahan dengan stok 0, lalu isi stok dari dapur:
     `node scripts/firebase-admin.cjs seed-ingredients ricebowltracker --zero-stock`
5. **Disarankan:** aktifkan App Check (gratis) untuk Android dan web.
   Aktifkan *enforcement* di kedua aplikasi pada waktu yang sama.
6. **Disarankan:** matikan pendaftaran email/kata sandi publik jika tidak dipakai.
   Authentication → Settings → User actions.
