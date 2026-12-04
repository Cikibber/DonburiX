# Arsitektur Folder Kode — Tugas 12

Tanggal: 4 Desember 2026. Branch: `v1.0_dev`.

Dokumen ini menjelaskan susunan folder DonburiX, alasan memilihnya, dan aturan
yang menjaga susunan itu tetap rapi. Rancangan awal di
[Architecture.md bagian 5](../../Architecture.md#5-struktur-proyek) adalah
target jangka panjang yang memuat backend dan Firebase. Dokumen ini
menggambarkan kode yang benar-benar ada.

## Gambaran repository

```text
DonburiX/
├── README.md, Architecture.md   Deskripsi produk dan rancangan sistem
├── apps/mobile/                 Aplikasi Flutter (Android, iOS, Web)
│   ├── lib/                     Kode aplikasi
│   ├── test/                    Test, susunannya mencerminkan lib/
│   └── web/                     index.html, ikon, manifest untuk build web
├── deploy/nginx/                Konfigurasi server untuk VPS atau Pi (Tugas 9)
├── scripts/                     Build web, deploy VPS, verifikasi lokal
├── .github/workflows/           CI, staging, dan deploy produksi
└── docs/tugasN/                 Laporan per tugas beserta bukti
```

Folder tingkat atas dipisah menurut **siapa yang memakainya**: `apps/` untuk
pengembang aplikasi, `deploy/` dan `scripts/` untuk proses rilis,
`.github/` untuk CI, dan `docs/` untuk reviewer. Bila nanti ada backend,
tempatnya `services/api/` di samping `apps/`, tanpa memindahkan apa pun.

## Kode aplikasi: `apps/mobile/lib/`

```text
lib/
├── main.dart            Titik masuk: membaca konfigurasi build, menyiapkan
│                        penyimpanan, memasang provider, menjalankan app
├── app.dart             MaterialApp, tema, gerbang login, navigasi bawah
├── core/                Hal teknis lintas fitur, tanpa aturan bisnis
│   ├── preferences.dart     Provider penyimpanan lokal
│   └── security_log.dart    Log keamanan satu baris JSON
└── features/            Satu folder per fitur
    ├── auth/            Masuk, keluar, profil
    ├── bowl_builder/    Racik bowl, katalog bahan, repository demo
    ├── cart/            Keranjang
    ├── orders/          Checkout, daftar dan detail pesanan, geofence, ETA
    └── kitchen/         Layar dapur (KDS) dan gerbang PIN
```

Setiap fitur memakai lapisan yang sama, tetapi hanya lapisan yang dibutuhkan:

| Lapisan | Isi | Contoh | Boleh mengimpor |
| --- | --- | --- | --- |
| `domain/` | Model data, aturan bisnis, validasi, kontrak repository. Dart murni, tanpa Flutter UI | `order_rules.dart`, `bowl_validation.dart`, `bowl_repository.dart` | `domain/` lain saja |
| `data/` | Implementasi repository: penyimpanan, sinkronisasi, simulasi backend | `demo_bowl_repository.dart` | `domain/`, `core/` |
| `state/` | Provider dan Notifier Riverpod. Menghubungkan UI dengan domain dan data | `session_provider.dart`, `order_providers.dart` | `domain/`, `data/`, `core/`, `state/` lain |
| `presentation/` | Layar dan widget | `checkout_screen.dart`, `widgets/ingredient_field.dart` | Semua lapisan di atas, `presentation/` lain untuk navigasi |

Arah ketergantungan selalu dari atas ke bawah tabel:
`presentation → state → data → domain`. `domain/` tidak pernah mengimpor
Flutter UI, Riverpod, atau penyimpanan. Aturan ini diperiksa dengan
mencari pernyataan `import` di setiap file `lib/`, dan saat ini tidak ada
pelanggaran.

Contoh: fitur `cart` hanya punya `presentation/` karena keranjang memakai
model dan provider dari `bowl_builder`. `kitchen` tidak punya `domain/`
karena status pesanan sudah diatur di `orders/domain/order_rules.dart`.
Folder kosong tidak dibuat.

### Alasan memilih susunan per fitur

1. **Satu perubahan, satu folder.** Bug di layar dapur hampir selalu
   selesai di `features/kitchen/` dan test-nya di `test/features/kitchen/`.
   Pada Tugas 10, 13 bug bisa dilacak ke folder fitur masing-masing.
2. **Nama folder sama dengan bahasa pengguna.** Racik, Keranjang, Pesanan,
   Dapur, dan Profil di navigasi aplikasi muncul lagi sebagai nama folder.
   Orang baru bisa menebak letak kode dari layar yang dilihatnya.
3. **Aturan bisnis bisa diuji tanpa UI.** Karena `domain/` adalah Dart
   murni, sebagian besar test menguji aturan seperti nomor pesanan, batas
   radius 500 m, dan penguncian PIN tanpa merender widget. Test ini cepat
   dan tidak rapuh.
4. **Siap diganti backend.** Layar dan provider hanya mengenal kontrak
   `BowlRepository` di `domain/`. Saat Firebase atau API ditambahkan, cukup
   menulis repository baru di `data/` dan mengganti satu override di
   `main.dart`. Layar tidak perlu diubah.
5. **Ukuran file tetap kecil.** File terbesar di `lib/` 555 baris
   (`demo_bowl_repository.dart`). Layar berkisar 240–275 baris.

### Alternatif yang tidak dipilih

| Alternatif | Bentuk | Alasan tidak dipilih |
| --- | --- | --- |
| Per jenis file | `screens/`, `widgets/`, `models/`, `services/` di tingkat atas (rancangan awal di Architecture.md) | Satu fitur tersebar di empat folder. Saat aplikasi tumbuh, tiap folder berisi puluhan file yang tidak saling berhubungan |
| Clean Architecture penuh | `entities/`, `usecases/`, `repositories/`, `datasources/` per fitur | Butuh banyak file pembungkus satu baris (use case yang hanya meneruskan panggilan). Untuk aplikasi tanpa backend ini, biayanya lebih besar dari manfaatnya |
| Satu file per layar tanpa lapisan | Semua logika di widget | Aturan bisnis tidak bisa diuji tanpa merender layar, dan tidak bisa dipakai ulang oleh layar dapur |

### Kompromi yang disadari

- `DemoBowlRepository` berada di `bowl_builder/data/`, tetapi juga
  menangani pesanan dan stok dapur. Ini karena satu simulasi backend
  menyimpan semuanya dalam satu `localStorage` dan harus menjaga stok serta
  pesanan tetap konsisten. Saat backend nyata ada, repository ini dipecah
  menjadi `OrderRepository` di `orders/data/` dan `StockRepository` di
  `kitchen/data/`.
- `orders/domain/order_models.dart` mengimpor `bowl_builder/domain/`
  karena pesanan berisi bowl. Ketergantungan antar fitur hanya terjadi pada
  lapisan yang sama atau ke bawah, tidak pernah dari `domain/` ke
  `presentation/`.

## Test: `apps/mobile/test/`

```text
test/
├── app_test.dart        Test app.dart (pita lingkungan staging)
├── core/                Test core/
├── features/<fitur>/    Test per fitur, nama folder sama dengan lib/features/
├── security/            Skenario keamanan lintas fitur (SEC-01 sampai SEC-07, Tugas 8)
├── regression/          Bug setelah deployment, nama test memuat nomor issue (Tugas 10)
└── support/             Helper bersama: override sesi, repository terkontrol, langkah UI
```

Pada Tugas 12 susunan test dirapikan:

| Sebelum | Sesudah | Alasan |
| --- | --- | --- |
| 16 file datar di `test/` | `test/features/<fitur>/` mencerminkan `lib/features/<fitur>/` | Test untuk sebuah file mudah ditemukan |
| Test mengimpor file test lain (`bowl_builder_widget_test.dart as shared`) | Helper dipindah ke `test/support/bowl_builder_harness.dart` dan `test/support/order_flow.dart` | Menjalankan satu file test tidak ikut memuat test dari file lain, dan helper punya tempat yang jelas |
| `SHARED_TASK_NOTES.md` dan `.claude/plans/` di root | Dihapus | Catatan eksperimen lama yang tidak berhubungan dengan kode |

Test `security/` dan `regression/` sengaja tidak dipecah per fitur, karena
dikelompokkan menurut sumbernya: daftar ancaman Tugas 8 dan daftar issue
Tugas 10. Reviewer bisa mencocokkan test dengan laporan satu per satu.

## Alur data, contoh: membuat pesanan

```text
CheckoutScreen (presentation)
  └─ membaca checkoutFormProvider, memanggil submit       (state)
       └─ BowlRepository.createOrder(CheckoutDraft)       (kontrak di domain)
            └─ DemoBowlRepository: validasi, potong stok,  (data)
               nomor urut via OrderIdRules, simpan localStorage
                 └─ watchOrders() memancarkan pesanan baru
                      └─ OrdersScreen dan KitchenScreen ter-update
```

## Cara menambah fitur baru

1. Buat `lib/features/<nama>/` dan mulai dari `domain/` (model dan aturan).
2. Tulis test di `test/features/<nama>/` lebih dulu.
3. Tambah `state/` bila layar perlu keadaan, `data/` bila perlu penyimpanan.
4. Layar di `presentation/`. Widget yang hanya dipakai fitur ini di
   `presentation/widgets/`. Widget yang dipakai lebih dari satu fitur
   pindah ke `core/`.
