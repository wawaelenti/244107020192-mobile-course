# Referensi Week 15

Ditinjau pada 4 Desember 2026. Sumber resmi berikut mendukung keputusan review,
bukan bukti bahwa seluruh kontrol project telah lulus. Temuan, test dan bukti
aktual tetap dirujuk melalui [security review](security-review.md) serta
[security testing](security-testing.md).

| Referensi | Penggunaan dalam praktikum / batas penerapan |
| --- | --- |
| [OWASP Mobile Top 10 2024](https://owasp.github.io/www-project-mobile-top-10/) | Penamaan kategori pada review AI. Tidak memakai nomor daftar Web Top 10/versi Mobile lama. |
| [OWASP MASVS](https://mas.owasp.org/MASVS/) | Area kontrol AUTH, STORAGE, NETWORK, PRIVACY dan CODE. Pemetaan area bukan sertifikasi atau skor risiko resmi; rubrik K x D adalah rubrik praktikum. |
| [OWASP MASTG-TEST-0244](https://mas.owasp.org/MASTG-TEST-0244/) | Rencana verifikasi pinning pada trafik aktual. Fault injection error sertifikat tidak menggantikan pemeriksaan ini. |
| [Android Auto Backup](https://developer.android.com/identity/data/autobackup) | Backup/extraction rules, termasuk kebutuhan pengujian transfer/restore pada OS/OEM target. Flag source saja tidak membuktikan perilaku perangkat. |
| [Android Network Security Configuration](https://developer.android.com/privacy-and-security/security-config) | Deklarasi cleartext, trust anchor dan konfigurasi jaringan Android. Penerapan pada transport Flutter/native perlu diuji, bukan diasumsikan seragam. |
| [Flutter: build dan release Android](https://docs.flutter.dev/deployment/android) | Signing, manifest, version/build dan artefak rilis. APK internal debug-signed tidak dianggap kandidat produksi yang disetujui. |
| [GitHub Actions: menggunakan secrets](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/use-secrets) | Rujukan penyimpanan/injeksi credential untuk workflow yang dibatasi. Dokumen ini tidak menyatakan Secrets/signing produksi Week 15 sudah dikonfigurasi atau dijalankan. |
| [FlutterFire setup](https://firebase.google.com/docs/flutter/setup) | Konfigurasi client Firebase berbeda dari material service account privat. Nilai konfigurasi tidak disalin ke laporan. |
| [Firebase Analytics Android: konfigurasi pengumpulan](https://firebase.google.com/docs/analytics/android/configure-data-collection) | Metadata pengumpulan Advertising ID/personalisasi; hasil manifest APK diperiksa pada tahap awal. Metadata SDK lain tetap perlu audit dashboard/perangkat. |
| [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) | Rujukan paket secure storage; versi project ditentukan lockfile, bukan halaman latest. Test plugin/fake bukan bukti Keystore/Keychain fisik. |
| [Dio IOHttpClientAdapter](https://pub.dev/documentation/dio/latest/io/IOHttpClientAdapter-class.html) | Kontrak adapter/validator certificate. Urutan validasi diperiksa pada source Dio terpasang; tidak menganggap callback sebagai bukti penolakan sebelum request dikirim. |
| [Dart FormatException.toString](https://api.dart.dev/dart-core/FormatException/toString.html) | Deskripsi dapat membawa bagian source. Temuan SEC-009 dibuktikan menggunakan parser dan marker sintetis pada SDK project. |
| [sqflite DatabaseException](https://pub.dev/documentation/sqflite/latest/sqflite/DatabaseException-class.html) | Konteks exception database. Detail SQL/argumen diperiksa pada source dependency terkunci; tidak mengarang bentuk exception native yang belum direproduksi. |

## Versi dan cara memverifikasi rekomendasi

`campus_notify/pubspec.lock` menggunakan Dio **5.11.1**,
FlutterSecureStorage **11.2.0**, sqflite **2.4.4+1** dan sqflite_common
**2.5.13+1**. Halaman `latest` dapat berbeda. Pemeriksaan API mengikuti
package_config serta source paket lokal yang dipakai analyzer/test; ringkasan
dan hash yang relevan ada di [bukti AI](ai-review-verification.json) dan
[bukti testing](security-testing-verification.json).

Jangan menerapkan opsi paket versi lama tanpa mencocokkan signature/deprecation.
Tidak ada upgrade dependensi untuk membuat angka test terlihat baik. Daftar
versi baru bukan temuan CVE, dan keyword scan bukan audit advisories atau bukti
bahwa semua secret sudah ditemukan. Setiap rekomendasi baru harus kembali ke
source, test/reproduksi serta platform yang benar-benar ditargetkan.
