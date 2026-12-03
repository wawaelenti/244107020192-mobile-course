# Week 15 - Secure Mobile Development

Latihan keamanan melanjutkan aplikasi **Campus Notify** dari praktikum Week 14,
commit `1c644106d51868dbd2953c1f9d9d63de344fd025`, versi `1.0.1+3`.
Salinan untuk hardening berada di [campus_notify](campus_notify/README.md), versi
`1.0.2+4`. Hanya source yang dilacak Git disalin; cache, binary, material signing,
dan tool rilis khusus Week 14 tidak dibawa.

[Threat model awal](docs/threat-model.md) memuat tujuh aset, ancaman yang relevan,
kontrol yang terlihat pada source, celah yang masih terbuka, dan tingkat risiko.
Hasil review dan perbaikan ada pada [security-review.md](docs/security-review.md),
status/risiko sisa serta alasan penerimaan terbatas pada
[risk-register.md](docs/risk-register.md), dan bukti visual pada
[screenshots](screenshots/README.md).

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

Hasil lokal: **72 test lulus**, analyze tanpa issue, format 65 file tanpa
perubahan, dan build APK ARM64 berhasil. Inspeksi 116 entri ZIP, manifest
terkompilasi, serta verifikasi signature berhasil. APK final versi `1.0.2+4`
tidak lagi meminta tiga permission iklan; signing masih debug internal.
Detail, fingerprint source dan hash APK ada pada [hasil verifikasi](docs/verification.json).

APK tidak disimpan di Git atau diunggah publik. APK release tanpa signing
eksternal adalah internal/debug-signed; bukan izin publikasi. Hasil aktual dan
hambatan pemeriksaan dicatat pada dokumen security review. Tidak menjalankan emulator.
