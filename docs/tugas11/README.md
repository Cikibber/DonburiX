# Branch Rilis, Staging, dan Pipeline Test → Build → Deploy — Tugas 11

Tanggal: 4 Desember 2026.

## Ringkasan

| Item | Hasil |
| --- | --- |
| Branch | `v1.0` (rilis), `v1.0_dev` (staging, perbaikan bug dan fitur), `v1.1` (versi berikutnya) |
| Pipeline staging | [`.github/workflows/staging.yml`](../../.github/workflows/staging.yml): Unit test → Build web → Deploy ke staging |
| Jumlah unit test | **329 test**, semua lulus (320 saat run 4, ditambah 9 test validasi lanjutan) |
| Bug yang difokuskan | [#17](https://github.com/Cikibber/DonburiX/issues/17) sesi tidak sinkron antar tab, [#18](https://github.com/Cikibber/DonburiX/issues/18) field log menimpa kunci inti |
| Staging | <https://cikibber.github.io/DonburiX/staging/> (pita STAGING, data terpisah dari produksi) |
| Produksi | <https://cikibber.github.io/DonburiX/> (tidak berubah) |

## Strategi branch

```text
main ──────────────●───────────────────────────────  produksi (GitHub Pages)
                   │
v1.0 ──────────────●  rilis 1.0 (= main 4073860), dibekukan
                    \
v1.0_dev             ●──●──●──✗──●   perbaikan bug, setiap push: test → build → deploy staging
                                  \
v1.1                               ●   versi berikutnya, dimulai dari staging yang sudah lulus
```

| Branch | Fungsi | Siapa yang mengubah | Deploy |
| --- | --- | --- | --- |
| `main` | Produksi | Merge dari branch dev setelah staging diuji | `deploy-web.yml` → `/DonburiX/` |
| `v1.0` | Rilis 1.0 yang dibekukan, titik awal perbaikan | Tidak diubah | Tidak ada |
| `v1.0_dev` | Staging: perbaikan bug dan fitur untuk 1.0 | Pengembang | `staging.yml` → `/DonburiX/staging/` |
| `v1.1` | Versi berikutnya, dibuat dari `v1.0_dev` setelah semua test hijau | Pengembang | Tidak ada. Pekerjaan 1.1 dilakukan di `v1.1_dev`, yang otomatis memakai pipeline yang sama karena filter `v*_dev` |

## Pipeline staging

Setiap push ke branch `v*_dev` menjalankan tiga job berurutan:

| Job | Isi | Bila gagal |
| --- | --- | --- |
| **Unit test** | `dart format`, `flutter analyze`, `flutter test` (320 test). Ringkasan lulus/gagal ditulis ke halaman run | Build dan deploy **dilewati** |
| **Build web (staging)** | `APP_ENV=staging BASE_HREF=/DonburiX/staging/ scripts/build-web.sh` | Deploy dilewati |
| **Deploy ke staging** | Hasil build disalin ke folder `staging/` pada branch `gh-pages` | Staging tetap versi lama |

Agar staging tidak tertukar dengan produksi:

- Build staging menampilkan pita **STAGING** di pojok kanan atas
  ([`lib/app.dart`](../../apps/mobile/lib/app.dart), diuji di
  `test/app_test.dart`).
- Staging dan produksi berada di origin yang sama (`cikibber.github.io`),
  jadi `localStorage` dipisah dengan prefix `flutter.staging.`
  ([`lib/main.dart`](../../apps/mobile/lib/main.dart)). Data uji di staging
  tidak mengubah pesanan atau stok di produksi.
- Deploy produksi (`deploy-web.yml`) menulis ke akar `gh-pages` dan tidak
  menghapus folder `staging/`. Keduanya memakai grup `concurrency` yang sama
  sehingga tidak menulis bersamaan.

## Bukti: riwayat run pada `v1.0_dev`

| # | Commit | Isi | Unit test | Build | Deploy | Run |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `e29f807` | Pipeline, perbaikan #17, 200 test baru | ✅ 319 lulus | ❌ gagal | ⏭ dilewati | [47251522876](https://github.com/Cikibber/DonburiX/actions/runs/47251522876) |
| 2 | `4bde51a` | Perbaikan skrip build | ✅ | ✅ | ✅ | [47252427114](https://github.com/Cikibber/DonburiX/actions/runs/47252427114) |
| 3 | `be248de` | Test #18 dibuka **sebelum** perbaikan (sengaja gagal) | ❌ 319 lulus, 1 gagal | ⏭ dilewati | ⏭ dilewati | [47252886457](https://github.com/Cikibber/DonburiX/actions/runs/47252886457) |
| 4 | `3399d00` | Perbaikan #18 | ✅ 320 lulus | ✅ | ✅ | [47253345249](https://github.com/Cikibber/DonburiX/actions/runs/47253345249) |

### Efek bila gagal

Run 3 menunjukkan apa yang terjadi bila satu test gagal:

1. Job **Unit test** merah. Anotasi run menulis `319 tests passed, 1 failed`.
2. Job **Build** dan **Deploy** ditandai *skipped* dan tidak berjalan sama
   sekali.
3. Folder `staging/` di `gh-pages` tidak berubah. Penguji tetap memakai
   versi dari run 2, jadi kode yang rusak tidak pernah sampai ke staging.
4. Setelah perbaikan di-push (run 4), pipeline hijau dan staging langsung
   diperbarui tanpa langkah manual.

Run 1 adalah kegagalan yang tidak disengaja: test lulus tetapi skrip build
berisi karakter `\n` yang salah (`Target file "n" not found.`). Efeknya sama,
deploy dilewati, lalu diperbaiki di run 2.

### Tangkapan layar

| | |
| --- | --- |
| Branch `v1.0`, `v1.0_dev`, `v1.1` | ![Branch](screenshots/00-branches.png) |
| Run 1: test lulus, build gagal, deploy dilewati | ![Run 1](screenshots/01-run-gagal-build.png) |
| Run 2: semua hijau, staging ter-deploy | ![Run 2](screenshots/02-run-hijau-deploy.png) |
| Run 3: 1 test gagal, build dan deploy dilewati | ![Run 3](screenshots/03-run-merah-test-gagal.png) |
| Run 4: setelah perbaikan, semua hijau | ![Run 4](screenshots/04-run-hijau-setelah-perbaikan.png) |
| Riwayat pipeline staging | ![Riwayat](screenshots/05-riwayat-staging-pipeline.png) |

## Bug yang diperbaiki di `v1.0_dev`

| Issue | Bug | Perbaikan | Test |
| --- | --- | --- | --- |
| [#17](https://github.com/Cikibber/DonburiX/issues/17) | Keluar di satu tab tidak mengeluarkan tab lain. Batasan yang tercatat di Tugas 10 | `SessionNotifier.syncFromStorage()` membaca ulang sesi tiap 2 detik dan membangun ulang sesi hanya bila isinya berubah | `test/features/auth/session_sync_test.dart`, 4 test |
| [#18](https://github.com/Cikibber/DonburiX/issues/18) | Field log keamanan bernama `event`, `level`, atau `ts` menimpa nilai asli. Ditemukan saat menambah unit test | `...fields` disebar sebelum kunci inti di `lib/core/security_log.dart` | `test/core/security_log_test.dart` |

### Validasi longgar yang ikut diperbaiki

Saat menulis 200 test baru, ditemukan tiga validasi yang terlalu longgar.
Ketiganya diperbaiki dengan test lebih dulu (7 test merah, lalu hijau):

| Validasi | Sebelum | Sesudah | File |
| --- | --- | --- | --- |
| Nomor pesanan | `DX-20261399-001` (bulan 13) dan `DX-20261131-001` (31 November) dianggap valid | Tanggal harus ada di kalender, urutan `000` ditolak | `lib/features/orders/domain/order_rules.dart` |
| Panjang nama | Emoji dihitung 2 karakter, jadi 21 emoji sudah melewati batas 40 | Dihitung per karakter Unicode (`runes`) | `lib/features/auth/domain/customer.dart` |
| Format email | `budi@mail..com` dan `budi@.mail.com` diterima | Setiap bagian domain tidak boleh kosong | `lib/features/auth/domain/customer.dart` |

## Unit test

Jumlah test naik dari 114 menjadi 320. Test baru terutama menguji aturan
bisnis tanpa UI, termasuk nilai batas (minimum−1, minimum, maksimum,
maksimum+1, kosong, spasi):

| File | Test | Yang diuji |
| --- | --- | --- |
| `test/features/orders/order_rules_test.dart` | 53 | Nomor pesanan 0/1/999/1000, ETA 8–45 menit, tabel transisi status |
| `test/features/auth/customer_test.dart` | 32 | Validasi nama 39/40/41 karakter, email 253/254/255 karakter, JSON |
| `test/features/bowl_builder/bowl_validation_test.dart` | 32 | Jumlah porsi 0/1/10/11, catatan 120/121, stok habis |
| `test/features/orders/geofence_test.dart` | 18 | Radius 500 m (499,9 m di dalam, 500,5 m di luar), koordinat tidak valid |
| `test/features/kitchen/kds_access_test.dart` | 17 | Kunci setelah 5 kali salah, sisa detik, buka tepat saat waktu habis |
| `test/features/bowl_builder/bowl_models_test.dart` | 16 | Harga, `formatRupiah`, JSON |
| `test/features/bowl_builder/demo_repository_test.dart` | 13 | Skenario kosong dan error, pembatalan ganda, restok |
| `test/features/orders/order_models_test.dart` | 13 | `copyWith`, JSON data lama, status tidak dikenal |
| `test/core/security_log_test.dart` | 6 | Format log, termasuk #18 |
| `test/features/auth/session_sync_test.dart` | 4 | #17 |
| `test/app_test.dart` | 2 | Pita STAGING |

Verifikasi lokal pada `3399d00`:

```text
dart format --output=none --set-exit-if-changed lib test   0 changed
flutter analyze                                            No issues found!
flutter test --coverage                                    +320: All tests passed!  (95,3%, 1270/1333)
APP_ENV=staging KDS_PIN=4826 BASE_HREF=/DonburiX/staging/ scripts/build-web.sh   OK
```

## Status staging

Staging online di <https://cikibber.github.io/DonburiX/staging/> sejak
4 Desember 2026. Sumber GitHub Pages dipindah dari artifact workflow ke branch
`gh-pages`, karena environment `github-pages` hanya mengizinkan deploy dari
`main`, sehingga branch `v1.0_dev` tidak bisa deploy lewat artifact. Akar
`gh-pages` berisi build produksi dari `main` (`4073860`), dan folder
`staging/` diisi pipeline staging.

Pemeriksaan di Chromium setelah perpindahan:

| Pemeriksaan | Hasil |
| --- | --- |
| `https://cikibber.github.io/DonburiX/` | `200`, tampilan sama seperti sebelumnya, tanpa pita |
| `https://cikibber.github.io/DonburiX/staging/` | `200`, base href `/DonburiX/staging/`, pita STAGING tampil |
| Masuk di staging | Sesi tersimpan sebagai `flutter.staging.donburix.session.v1`. Kunci produksi `flutter.donburix.*` tidak berubah |
| Konsol | Tidak ada error |

| Staging | Produksi |
| --- | --- |
| ![Staging dengan pita STAGING](screenshots/06-staging-live.png) | ![Produksi tanpa pita](screenshots/07-produksi.png) |

Setelah staging diuji, `v1.0_dev` di-merge ke `main`. Sejak itu
`deploy-web.yml` di `main` menulis build produksi ke akar `gh-pages` tanpa
menyentuh folder `staging/`, dan perbaikan #17, #18, serta validasi di atas
ikut tayang di produksi.
