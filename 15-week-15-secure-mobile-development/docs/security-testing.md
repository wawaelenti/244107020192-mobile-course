# Testing dan verifikasi keamanan

Lanjutan 4 Desember 2026, baseline `3af59f6` (AI Challenge). Versi source tetap
`1.0.2+4`; belum ada build/unggahan distribusi baru. Hasil test berikutnya
disimpan pada [security-testing-verification.json](security-testing-verification.json).
Laporan 72/81 test, APK, serta screenshot sebelumnya tetap snapshot tahap
masing-masing, bukan bukti pengujian native perubahan ini.

## Desain yang dapat diganti saat test

- [TokenStore](../campus_notify/lib/data/token_store.dart) adalah
  `abstract interface class`, dengan save, readAccess, readRefresh dan clear.
  Parameter save tetap bernama agar pemanggil lama tidak tertukar access/refresh.
  readRefresh ditambahkan pada kontrak karena aplikasi memang melakukan rotasi.
- [SecureTokenStore](../campus_notify/lib/data/secure_token_store.dart)
  mengimplementasikan kontrak dengan FlutterSecureStorage. Provider produksi
  mengembalikan implementasi ini; pemanggil API/provider hanya memerlukan kontrak.
- [SessionRepository](../campus_notify/lib/data/auth_repository.dart)
  memisahkan login/refresh dari transport. AuthRepository adalah implementasi
  Dio. Test dapat mengimplementasikan kontrak tanpa mewarisi backend produksi.
- [FakeTokenStore](../campus_notify/test/support/security_fakes.dart)
  mengimplementasikan kontrak dengan memori, access/refresh terpisah, counter,
  serta fault injection read/save/delete. `MemorySession` adalah alias untuk
  fixture Week 15 yang sudah ada, bukan implementasi platform kedua.
- Provider menerima override; seluruh test memakai token dan data sintetis.
  Tidak ada credential produksi, request ke Firebase, Gemini atau backend publik.

## Perilaku yang diperkuat

1. Token kosong ditolak sebelum write; kegagalan write kedua mencoba rollback
   seluruh credential. `clear()` mencoba access, refresh, dan BYOK meskipun salah
   satu delete gagal, menjaga quota/setting, lalu melaporkan kegagalan dengan
   pesan tetap. Tidak memakai `deleteAll` dan tidak memindahkan token ke plaintext.
2. Error pembacaan token tidak dibiarkan keluar dari interceptor async tanpa
   menyelesaikan handler. Request ditolak sebelum transport, sesi UI ditutup.
   Error read-refresh/save ketika 401 juga menolak request tanpa retry tambahan.
3. Logout menutup state UI terlebih dahulu. Jika delete platform gagal, state
   menjadi error aman dan tetap tidak terautentikasi; tidak mengklaim data telah
   terhapus. Startup tidak mengizinkan sesi hanya karena token tersimpan.
4. 403 diperlakukan sebagai penolakan izin, tanpa refresh atau logout otomatis.
   Error sertifikat memiliki pesan tetap dan tidak memicu refresh token.

Penanganan error ini berasal dari review statis jalur async pada baseline,
lalu diuji dengan fault injection. Tidak mengklaim bug platform direproduksi
pada Android nyata. Perubahan tidak menjamin write pasangan bersifat atomik:
rollback/delete bisa gagal juga. Credential yang tertinggal harus ditangani
melalui pemulihan storage dan revokasi server; UI tertutup bukan bukti penghapusan.

## Matriks skenario dan batas bukti

| Tingkat / skenario | Bukti yang dijalankan atau disiapkan | Apa yang belum dibuktikan |
| --- | --- | --- |
| Unit: simpan dan logout | [token_store_test.dart](../campus_notify/test/token_store_test.dart): fake menghapus dua token, adapter secure-storage menyimpan pasangan serta menghapus credential saja. | Keystore/Keychain/flash fisik tidak dijalankan. |
| Unit: storage error | Token kosong, write kedua gagal/rollback, delete gagal tetap mencoba semua key, read error tidak membawa detail mentah. | Crash/power loss saat write dan rollback gagal pada perangkat. |
| Unit: input tidak valid | [session_negative_test.dart](../campus_notify/test/session_negative_test.dart): login tidak valid dan refresh kosong ditolak sebelum adapter. | Aturan password, JWT signature/expiry/revokasi server nyata. |
| Unit: 401 dan storage error | Error read-access/read-refresh/save ditolak tanpa hang/retry tak terbatas; logout error tetap menutup akses UI. Regresi lama memeriksa satu retry dan rotasi pasangan. | Refresh serentak/race dengan logout belum menjadi bukti concurrency lengkap. |
| Negatif: objek pemilik lain / 403 | Request fixture `/notes/other-owner-fixture` menerima 403 dari fake backend, tidak menghasilkan data sukses, tidak refresh/menghapus sesi. Pesan UI aman. | **Bukan bukti otorisasi objek server.** Backend riil belum ada dan isolasi catatan lokal SEC-006 tetap terbuka. |
| Widget: login dan akses ditolak | [security_session_flow_test.dart](../campus_notify/test/security_session_flow_test.dart) memakai MyApp/router/form asli; route pengumuman ditolak sebelum login dan setelah logout. | Tidak membuktikan endpoint server menerapkan guard yang sama. |
| Widget: sesi dicabut | Login, buka catatan, respons API 401, refresh ditolak 401: access/refresh hilang, UI kembali login dan layar catatan tertutup. | Revocation list/expiry server hanya disimulasikan, bukan diverifikasi layanan. |
| Komponen terintegrasi: refresh/logout | [security_session_flow.dart](../campus_notify/test/support/security_session_flow.dart) menghubungkan form, provider, AuthRepository, API interceptor, fake store dan router; memeriksa dua header access sebelum/sesudah rotasi dan refresh token baru. | Backend/storage masih fake; pelaksanaan sebagai build perangkat belum dilakukan. |
| Komponen terintegrasi: sertifikat ditolak | Adapter menyuntikkan `DioException.badCertificate`; tidak menghasilkan respons sukses, tidak refresh, pesan tetap dan sesi tidak dirotasi. | **Fault injection, bukan TLS/pinning nyata.** Tidak menyatakan credential belum mencapai jaringan. |
| Integration entry perangkat | [integration_test/security_session_test.dart](../campus_notify/integration_test/security_session_test.dart) mendaftarkan tiga alur komponen yang sama dengan IntegrationTestWidgetsFlutterBinding. Entry diperiksa analyze; alur dijalankan lokal sebagai widget test. | Entry native belum dijalankan: tidak ada Android terhubung, tidak memakai emulator. |
| Regresi | Seluruh unit/widget test, termasuk catatan, AI, privacy/error, login dan refresh lama. | Tidak menggantikan pengujian perangkat atau pentest. |

## Pinning: batas implementasi dan langkah perangkat

Saat ini aplikasi memiliki HTTPS/origin policy dan network-security config,
**belum memiliki pin certificate/SPKI produksi**. Backend placeholder tidak
menyediakan sertifikat/pin yang dapat diverifikasi. Jangan menanam pin acak atau
menganggap system CA trust sebagai certificate pinning. Pengujian negatif yang
berjalan hanya memeriksa kontrak penanganan kegagalan sertifikat.

[Dokumentasi IOHttpClientAdapter](https://pub.dev/documentation/dio/latest/io/IOHttpClientAdapter-class.html)
menjelaskan validator leaf certificate; API dicocokkan dengan source terpasang
Dio **5.11.1**, `lib/src/adapters/io_adapter.dart`. Pada implementasi itu,
`validateCertificate` dipanggil setelah respons request tersedia. Menempelkan
validator tersebut saja tidak membuktikan penolakan terjadi sebelum body/header
dikirim. Jangan menyalin callback yang selalu menerima sertifikat tidak dipercaya.

Verifikasi native berikut **masih tertunda**, mengacu pada
[OWASP MASTG-TEST-0244](https://mas.owasp.org/MASTG-TEST-0244/):

1. Pemilik endpoint menyediakan origin, sertifikat/pin terverifikasi, backup pin
   dan rencana rotasi. Pilih implementasi pinning yang benar-benar mengendalikan
   transport target; tinjau Dart IO, native Android/iOS dan Web secara terpisah.
2. Pada build uji sendiri dan perangkat sah, gunakan akun/data khusus pengujian.
   Buktikan koneksi valid diterima serta pin salah, cert tidak dipercaya dan
   cert kedaluwarsa ditolak, tanpa fallback/insecure override.
3. Amati server/proxy uji untuk memastikan credential/payload tidak dikirim ke
   endpoint yang ditolak. Catat OS, device, build/commit, hasil dan bukti aman.
4. Uji secure storage asli, delete/restore, cold start, logout, sesi dicabut dan
   kegagalan platform; jangan menjadikan fake/platform mock sebagai bukti native.

## Perintah dan hasil

Dari folder `campus_notify`, jalankan pemeriksaan berurutan:

```powershell
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --no-pub
flutter test --no-pub --reporter expanded
python tool/security_scan.py
```

Entry integration untuk perangkat saat tersedia (**belum dijalankan**):

```powershell
flutter devices
flutter test integration_test/security_session_test.dart -d <device_id>
flutter test integration_test/app_test.dart -d <device_id>
```

Selama pengembangan, 12 unit test baru lulus pada percobaan pertama; tiga
fixture widget sempat gagal akibat finder tombol yang tidak sesuai, kemudian
pembersihan resource membaca provider yang sudah disposed. Fixture diperbaiki
tanpa mengubah asersi alur. Ini kesalahan test, bukan bukti bug autentikasi.
Hasil regresi final dicatat pada JSON bukti; tidak mengarang hasil native.

| Pemeriksaan final | Hasil aktual |
| --- | --- |
| Format | Exit 0; 73 file Dart, 0 perubahan. |
| `flutter analyze --fatal-infos --no-pub` | Exit 0; tidak ada issue, termasuk source entry integration. |
| `flutter test --no-pub --reporter expanded` | Exit 0; **96 test lulus**. Ada 12 unit test dan 3 alur widget baru. |
| Keyword scan | Exit 0; 10 file dengan indikator, semua ditinjau dalam konteks, tanpa menyalin nilainya. Bukan audit secret/CVE menyeluruh. |
| Native integration/storage/pinning | Belum dijalankan; tidak ada klaim lulus atau screenshot hasil perangkat. |

Keputusan tetap **HOLD untuk produksi/perluasan beta**. Pemilik backend perlu
menguji akses objek antar akun dan revokasi; pemilik mobile melengkapi storage,
pinning, rotasi sertifikat dan concurrency di perangkat. Test lokal hanya
menutup skenario yang dinyatakan pada matriks ini.
