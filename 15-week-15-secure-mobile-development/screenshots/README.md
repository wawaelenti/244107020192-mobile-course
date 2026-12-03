# Bukti visual review keamanan

Gambar 01 dan 02 adalah hasil capture frame aplikasi yang dirender Flutter test engine
(`RenderRepaintBoundary.toImage`), bukan gambar AI dan bukan screenshot HP,
emulator, layanan Firebase, atau hasil uji penetrasi perangkat.

Ketiga gambar adalah snapshot hardening awal commit `1d9a53e`. Perubahan
SEC-009 sesudahnya memiliki [bukti test tersendiri](../docs/ai-security-review.md);
gambar ini tidak menyatakan APK/UI native hasil refactor sudah diuji ulang.

| Berkas | Apa yang benar-benar ditunjukkan |
| --- | --- |
| [01-sec001-before.png](01-sec001-before.png) | Baseline dari source Week 14 yang disalin sebelum hardening: pasangan input sintetis diterima lokal dan Home menampilkan `Login berhasil`. Tidak memakai backend. |
| [02-sec001-after.png](02-sec001-after.png) | Source yang diperbaiki dengan adapter HTTPS uji mengembalikan 401: tetap di login, sesi tidak disimpan, pesan server tidak terlihat. Kedua field dikosongkan sebelum capture. |
| [03-security-results.png](03-security-results.png) | Screenshot Chrome headless atas [dokumen lokal](review-evidence.html) yang dihasilkan dari JSON pemeriksaan aktual: 72 test lulus, analyze exit 0, APK diperiksa, serta risiko yang masih terbuka. Ini bukan screenshot terminal, Android, atau dashboard. |

Font lokal dimuat agar teks pada Flutter widget test terbaca; beberapa glyph
ikon pada lingkungan test dapat berbeda dari perangkat nyata. Ukuran frame
1120 x 800. Gambar tidak memuat nilai credential/input, data pribadi, atau
hasil pengamatan dashboard yang dibuat-buat.

Baseline diambil sebelum perubahan source: file auth/API/storage/main/manifest
diverifikasi identik dengan Week 14. [Metadata baseline](baseline-capture.json)
memuat commit, hash gambar, dan jenis capture. [Arsip script baseline](baseline-login-test.dart.txt)
memakai placeholder untuk input; bukan source test yang dijalankan pada code
yang sudah diperbaiki. Reproduksi baseline memerlukan source commit tersebut.

Untuk memperbarui capture sesudah perbaikan dari folder `campus_notify`:

```powershell
flutter test --no-pub test/security_evidence_test.dart
```

Input dan response pada test itu sintetis. Perintah memperbarui gambar sesudah
perbaikan saja; jangan mengganti gambar baseline dengan UI versi baru. Detail
storage/network/log dan batas buktinya ada pada [security review](../docs/security-review.md).

Untuk memperbarui dokumen ringkasan jalankan `python tool/capture_review_page.py`
dari project. Capture browser dilakukan dengan profil sementara terisolasi;
tidak memakai akun atau cookie pribadi. Hash ketiga PNG dicatat dalam
[verification.json](../docs/verification.json).
