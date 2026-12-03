# Week 15 - Secure Mobile Development

Latihan keamanan melanjutkan aplikasi **Campus Notify** dari praktikum Week 14,
commit `1c644106d51868dbd2953c1f9d9d63de344fd025`, versi `1.0.1+3`.
Salinan untuk hardening berada di [campus_notify](campus_notify/README.md), versi
`1.0.2+4`. Hanya source yang dilacak Git disalin; cache, binary, material signing,
dan tool rilis khusus Week 14 tidak dibawa.

## Tujuan dan ruang lingkup

Tujuannya adalah mengenali ancaman Campus Notify, memprioritaskan hardening,
dan menguji apakah kontrol client berperilaku sesuai kontrak ketika dependency
berhasil maupun gagal. Hasil review harus dapat ditelusuri ke source, test,
atau artefak nyata; jumlah test bukan ukuran keamanan aplikasi.

Ruang lingkup meliputi login/access-refresh token, penyimpanan sesi dan catatan
offline, komunikasi Dio, pemrosesan AI, telemetry Firebase, manifest Android,
backup, permission, signing dan pengelolaan konfigurasi. Pengujian yang dilakukan
adalah unit/widget dan integrasi komponen dengan fake, ditambah build/inspeksi
APK pada tahap awal. Backend nyata, kontrol akses layanan, iOS, Keystore/Keychain,
TLS/pinning, backup OEM dan dashboard belum diverifikasi pada perangkat/layanan.
Tidak memakai emulator atau credential produksi.

[Threat model awal](docs/threat-model.md) memuat tujuh aset, ancaman yang relevan,
kontrol yang terlihat pada source, celah yang masih terbuka, dan tingkat risiko.
Hasil review dan perbaikan ada pada [security-review.md](docs/security-review.md),
status/risiko sisa serta alasan penerimaan terbatas pada
[risk-register.md](docs/risk-register.md), dan bukti visual pada
[screenshots](screenshots/README.md).

## Ringkasan hasil dan kelengkapan tugas

Status rilis tetap **HOLD untuk produksi/perluasan beta**. Regresi terbaru
berasal dari commit `070344b`: 96 test lulus, analyze tanpa issue, format 73
file tanpa perubahan. Perubahan penutup ini hanya dokumentasi; pemeriksaan
Flutter tersebut tidak diklaim dijalankan ulang. APK debug-signed yang diperiksa
berasal dari tahap awal, bukan binary source terbaru.

| Deliverable | Isi dan bukti |
| --- | --- |
| [README.md](README.md) | Tujuan, ruang lingkup, ringkasan, cara verifikasi, keterbatasan, dan jawaban refleksi. |
| [docs/threat-model.md](docs/threat-model.md) | Tujuh aset, ancaman, kontrol baseline dan skor risiko awal. |
| [docs/security-review.md](docs/security-review.md) | Temuan, bukti sebelum/sesudah, dampak, mitigasi dan status; menghubungkan review AI dan tahap testing. |
| [docs/risk-register.md](docs/risk-register.md) | Risiko sisa, pemilik tindak lanjut, batas penerimaan dan penghalang rilis. |
| [Hardening dan verifikasi](docs/security-review.md#matriks-hardening-dan-verifikasi) | Pemetaan setiap perbaikan prioritas tinggi ke kode, test atau bukti konfigurasi/artefak. |
| [screenshots/](screenshots/README.md) | Dua capture frame Flutter sebelum/sesudah dan satu capture browser laporan lokal; data sintetis, bukan bukti Android/dashboard. |
| [Industry challenge](docs/industry-challenge.md) | Skenario kampus, tiga aset kritis, dua kontrol wajib, dua risiko diterima terbatas, rencana satu sprint dan trade-off. |
| [Referensi](docs/references.md) | Sumber resmi dan batas penerapannya terhadap versi/platform project. |

## Testing dan verifikasi keamanan

`TokenStore` kini berupa kontrak; `SecureTokenStore` adalah implementasi
produksi, sedangkan `FakeTokenStore` tidak bergantung pada plugin. Login/refresh
juga memiliki kontrak `SessionRepository`. Test baru mencakup pembersihan token,
error storage, input tidak valid, 401/403, penolakan route, sesi dicabut,
rotasi token dan logout. Entry integration perangkat tersedia.

[Matriks pengujian](docs/security-testing.md) menjelaskan apa yang dibuktikan
dan apa yang masih tertunda. Error sertifikat baru diuji melalui fault
injection; **pinning nyata belum diterapkan/diverifikasi**. Test objek pemilik
lain memakai fake 403, bukan bukti otorisasi server. Tidak memakai emulator.
Hasil terbaru ada pada [security-testing-verification.json](docs/security-testing-verification.json).
**96 test lulus**, termasuk 12 unit dan 3 alur widget baru; analyze tanpa issue,
format 73 file tanpa perubahan. Entry integration diperiksa analyze tetapi belum
dijalankan sebagai build perangkat.
Dokumen AI Challenge dan APK/screenshot di bawah adalah snapshot tahap sebelumnya.

## AI Challenge lanjutan

[Review AI dengan verifikasi](docs/ai-security-review.md) memuat prompt dengan
potongan kode tersamarkan, hipotesis OWASP Mobile Top 10 **2024**, koreksi false
positive/negative, pemeriksaan versi paket, dan keputusan refactoring.
Temuan tinggi baru **SEC-009** terbukti melalui test: JSON rusak dapat membawa
isi sumber ke pesan error. Repository catatan dan UI kini memakai pesan tetap,
tanpa men-stringify atau meneruskan exception mentah. Draft, kegagalan, dan
retry tetap diperiksa; tidak menghapus data rusak secara otomatis.

Hasil lanjutan: **81 test lulus** (9 test privasi baru), analisis tanpa issue,
dan format 67 file tanpa perubahan. 20 test terarah juga lulus; test reproduksi
sebelum refactoring gagal sesuai dugaan kebocoran. Rincian dicatat pada
[ai-review-verification.json](docs/ai-review-verification.json).
Hasil 72 test, APK dan tiga screenshot pada review awal adalah snapshot sebelum
challenge (commit `1d9a53e`); APK belum dibangun ulang untuk refactor ini.

## Perbaikan nyata

1. Mengganti autentikasi mock dengan kontrak HTTPS backend, memverifikasi sesi
   tersimpan, menangani pasangan token yang dirotasi, dan menolak kegagalan.
2. Menahan request di luar origin API/HTTP sebelum membaca token, menonaktifkan
   redirect otomatis dan membatasi timeout.
3. Menghapus credential logout secara spesifik termasuk key AI, menjaga quota,
   dan menolak cache AI jika key sudah dihapus.
4. Membatasi error telemetry/UI ke pesan aman, stack yang diizinkan, tanpa body
   provider mentah dan tanpa pelaporan rekursif ketika SDK gagal.
5. Menonaktifkan backup/extraction data aplikasi dan menyatakan kebijakan
   cleartext/system-CA Android.
6. Menghapus tiga permission iklan yang ditemukan pada APK hasil merge SDK dan
   menonaktifkan pengumpulan Advertising ID/personalisasi iklan default.
7. Mengganti pesan error catatan dengan kategori tetap, tanpa men-stringify
   exception, sambil menjaga draft dan retry.
8. Memisahkan kontrak storage/sesi; menangani kegagalan read/save/delete,
   mencoba rollback pasangan token, dan menutup akses UI saat logout gagal.

Manajemen secrets memakai [konfigurasi publik](campus_notify/config/public.example.json)
dan [aturan ignore](campus_notify/.gitignore) yang terpisah dari credential.
[Gradle](campus_notify/android/app/build.gradle.kts) membaca signing dari file
eksternal melalui `ANDROID_KEY_PROPERTIES` dan menolak konfigurasi eksternal
yang tidak lengkap. Tanpa konfigurasi itu build masih memakai debug signing.
Keystore/password tidak disimpan dalam source, dokumen atau screenshot.
Nama environment/URL API serta konfigurasi client Firebase bukan secret;
`--dart-define` bukan penyimpanan rahasia. Key Gemini tetap BYOK runtime dan
risiko ekstraksinya belum selesai. Konfigurasi GitHub Secrets/signing produksi
dan akses layanannya tidak diklaim telah disiapkan untuk Week 15.

Backend default tetap placeholder. Kontrak backend, otorisasi server, isolasi
akun catatan, perlindungan perangkat dan review metadata layanan belum terbukti
siap produksi. **HOLD untuk perluasan distribusi**; test lokal bukan pentest.

## Menjalankan pemeriksaan

Jalankan berurutan dari `campus_notify`, terutama test dan build karena keduanya
dapat memperbarui registrasi plugin generated:

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --no-pub
flutter test --no-pub --reporter expanded
python tool/security_scan.py
flutter build apk --release --target-platform android-arm64
python tool/audit_apk.py build/app/outputs/flutter-apk/app-release.apk --output ../docs/apk-audit.json
```

Hasil historis tahap awal (`1d9a53e`): **72 test lulus**, analyze tanpa issue, format 65 file tanpa
perubahan, dan build APK ARM64 berhasil. Inspeksi 116 entri ZIP, manifest
terkompilasi, serta verifikasi signature berhasil. APK final versi `1.0.2+4`
tidak lagi meminta tiga permission iklan; signing masih debug internal.
Detail, fingerprint source dan hash APK ada pada [hasil verifikasi](docs/verification.json).

APK tidak disimpan di Git atau diunggah publik. APK release tanpa signing
eksternal adalah internal/debug-signed; bukan izin publikasi. Hasil aktual dan
hambatan pemeriksaan dicatat pada dokumen security review. Tidak menjalankan emulator.

## Alternatif dan keterbatasan bukti

Tidak ada perangkat Android terhubung dan emulator tidak digunakan. Fake
TokenStore, adapter Dio, mock SDK dan Flutter renderer dipakai agar skenario
gagal/sukses konsisten tanpa jaringan. Entry integration tersedia, tetapi
pelaksanaannya sebagai build perangkat masih tertunda. Inspeksi ZIP/manifest
dan signature APK hanya membuktikan bagian artefak yang diperiksa, bukan
keamanan runtime storage/TLS. Pinning belum diterapkan; `badCertificate` hanya
disimulasikan. Respons fake 403 bukan bukti otorisasi objek backend.

Dashboard Firebase, IAM/retensi provider, signing produksi, distribusi dan
pengujian dua akun nyata belum memiliki bukti pada tahap ini. Tidak ada
screenshot layanan atau hasil instalasi yang dibuat-buat. Detail alternatif
dan pekerjaan tertunda ada pada [matriks testing](docs/security-testing.md).

## Mini Project / Industry Challenge

Skenario yang dipilih tetap Campus Notify untuk pengumuman kampus dan catatan
praktikum pribadi. [Security review skenario](docs/industry-challenge.md)
memprioritaskan sesi, catatan pribadi dan data diagnostik. Dua kontrol wajibnya
adalah otorisasi/isolasi pemilik yang dapat diverifikasi serta minimisasi
diagnostik pada batas aplikasi. Dua penerimaan terbatas adalah hilangnya
pemulihan backup dan berkurangnya detail diagnosis pada demo sintetis.
Rencana verifikasi sepuluh hari kerja merupakan usulan, bukan pekerjaan atau
persetujuan pemilik layanan yang sudah terlaksana.

## Refleksi

### Risiko keamanan apa yang paling berdampak pada aplikasi Anda dan mengapa?

Risiko terbesar adalah akses catatan tanpa pemisahan pemilik yang dapat
dibuktikan (SEC-001/SEC-006). Login mock awal sudah diganti dengan kontrak
backend, tetapi backend nyata belum diaudit dan catatan lokal masih global per
perangkat/browser. Guard UI tidak mencegah pengguna lain membaca objek bila
penyimpanan atau server tidak menegakkan pemiliknya. Karena catatan bisa berisi
informasi pribadi, dampaknya mengenai kerahasiaan dan integritas data. Test
fake 403 tidak cukup untuk menutup risiko ini.

### Kontrol mana yang gagal atau belum ada, dan bagaimana Anda memprioritaskan perbaikannya?

Kontrol awal yang lemah meliputi autentikasi lokal simulasi, penambahan bearer
tanpa pembatasan origin, penerusan error mentah, serta backup yang tidak
dinyatakan. Jalur itu sudah diperbaiki dan diperiksa secara lokal. Fault
injection berikutnya juga menguji kegagalan storage dan logout. Prioritas
selanjutnya adalah otorisasi server/isolasi catatan serta migrasi pemilik yang
aman, lalu verifikasi revokasi, storage/backup/TLS dan penanganan kegagalan pada
perangkat. Pinning/rotasi, retensi monitoring, BYOK dan signing produksi perlu
ditinjau sesuai batas kepercayaan. Risiko tinggi tidak diterima hanya karena
jadwal habis atau semua unit test lulus.

### Bagian mana dari hasil AI yang Anda tolak setelah verifikasi, dan apa alasannya?

Saya menolak menjadikan dugaan token plaintext dan SQL injection sebagai
temuan terbukti. Implementasi token memakai FlutterSecureStorage, sedangkan
query catatan menggunakan tabel/order tetap dan insert berbasis map pada jalur
yang ditinjau. Saya juga tidak menerima klaim bypass JWT dari pemeriksaan
client saja: format token dan validasi server belum dibuktikan. Sebaliknya,
dugaan kebocoran detail error JSON diterima setelah test benar-benar gagal
karena sumber sintetis masuk ke pesan. Koreksi dan batas kesimpulannya ada
pada [review AI](docs/ai-security-review.md).

### Risiko sisa apa yang Anda terima, dan dengan justifikasi apa?

Saya menerima secara terbatas hilangnya pemulihan backup untuk demo dengan
data sintetis (SEC-005), karena fixture dapat dibuat ulang dan menghindari
salinan data yang tidak diperlukan. Saya juga menerima berkurangnya detail
diagnosis akibat pesan/stack yang disaring (SEC-004/SEC-009), demi mengurangi
penyebaran isi catatan atau payload melalui laporan error. Keduanya hanya
keputusan teknis praktikum, ditinjau kembali sebelum data nyata, perangkat
tester lain atau perluasan distribusi. Risiko isolasi akun, backend, metadata
layanan dan credential fisik yang tertinggal ketika delete gagal **tidak
diterima untuk produksi**. Pemilik produk/layanan belum memberikan persetujuan
rilis; status keseluruhan tetap HOLD.

## Referensi

Referensi utama adalah [OWASP MASVS](https://mas.owasp.org/MASVS/) dan
[OWASP Mobile Top 10 2024](https://owasp.github.io/www-project-mobile-top-10/).
Panduan platform, Flutter, paket dan secrets beserta cara memakainya tercatat
pada [docs/references.md](docs/references.md). Referensi mendukung pemeriksaan;
keberadaan tautan bukan bukti kontrol telah lolos pada perangkat.
