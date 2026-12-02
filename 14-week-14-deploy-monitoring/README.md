# Week 14 · Deploy dan Monitoring

Praktikum ini menyiapkan kandidat internal **Campus Notify `1.0.1+3`** dari project Week 13. [Catatan rilis](RELEASE_NOTES.md) memuat perubahan dan batasan. Kode berada di [campus_notify](campus_notify/README.md).

## Source dan versi kandidat

Versi pada `pubspec.yaml` menyatakan versi aplikasi `1.0.1` dan build number `3`. Patch dinaikkan untuk perbaikan kompatibilitas Android Gradle Plugin; build number naik dari `2` untuk kandidat berikutnya. Source dasar Week 13 sudah dibersihkan dari test probe kegagalan sementara.

Kandidat dibangun dari commit yang dibekukan. [Tool persiapan kandidat](campus_notify/tool/prepare_candidate.dart) menolak source Week 14 atau workflow kandidat yang belum di-commit, merekam `git rev-parse HEAD`, menjalankan pemeriksaan, lalu memastikan source dan commit tidak berubah selama proses. Perubahan pada praktikum lain tidak dimasukkan ke kandidat.

Commit lengkap, waktu, versi Flutter/Dart, exit code tiap perintah, log, ukuran AAB, dan SHA-256 dicatat pada receipt privat `candidate.json`. Commit yang menghasilkan AAB harus dicocokkan dengan SHA pada hasil CI, bukan sekadar nama branch atau run terbaru.

## Pemeriksaan dan build

Dari folder project:

```powershell
cd 14-week-14-deploy-monitoring/campus_notify
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
flutter build appbundle --release
```

Untuk menjalankan urutan yang sama beserta pencatatan dan salinan privat setelah source di-commit:

```powershell
dart run tool/prepare_candidate.dart
```

Tool menghentikan proses pada perintah pertama yang gagal. AAB baru disalin setelah seluruh pemeriksaan berhasil dan source masih bersih. Receipt gagal tetap disimpan untuk diagnosis; keberadaan AAB saja tidak menandakan kandidat telah lulus.

Output standar Flutter adalah `campus_notify/build/app/outputs/bundle/release/app-release.aab`. Salinan kandidat dan log disimpan di:

```text
releases/<versi+build>/<commit-12-karakter>/<waktu-UTC>/
  campus-notify-<versi+build>.aab
  candidate.json
  01_pub_get.log
  02_format.log
  03_analyze.log
  04_test.log
  05_appbundle.log
```

Folder `releases/`, output `build/`, serta file APK/AAB diabaikan Git. Salinan lokal bukan layanan hosting; jangan membagikan folder tersebut, mengunggah bundle ke repository publik, atau memakai link unduhan publik. Jika dipindahkan untuk distribusi internal, gunakan penyimpanan dengan kontrol akses dan cocokkan SHA-256 dengan receipt.

## CI pada source kandidat

[Workflow Week 14](../.github/workflows/week14-release-candidate.yml) memeriksa folder ini pada push branch kandidat, `main`/`develop`, pull request yang relevan, atau pemicu manual. Flutter CI dipin ke `3.50.1`, Java ke `17`. Versi toolchain dicatat, lalu dependency, versioning, format, analisis, test, dan build AAB dijalankan berurutan.

CI hanya menulis commit dan fingerprint AAB pada ringkasan run. **Tidak ada langkah `upload-artifact`, publikasi GitHub Releases, atau upload Play Store.** AAB pada runner tidak dipublikasikan; kandidat yang disimpan untuk pekerjaan ini adalah salinan lokal dengan receipt. Hash AAB lokal dan CI tidak diasumsikan identik karena lingkungan build bisa berbeda; setiap file diidentifikasi oleh hash dan asal buildnya sendiri.

Status CI yang ditautkan pada receipt harus `success`, memeriksa commit yang sama, dan mencakup analisis serta test yang lulus. CI dari Week 13, commit berbeda, atau hasil lokal tidak boleh dicatat sebagai kelulusan CI Week 14. Hasil eksekusi nyata dicatat setelah pemeriksaan selesai.

## Release dan signing

Mengikuti [panduan signing resmi Flutter](https://docs.flutter.dev/deployment/android#sign-the-app), konfigurasi release membaca properti signing dari file eksternal jika environment `ANDROID_KEY_PROPERTIES` ditentukan. Environment ini berisi **path absolut file**, bukan password atau keystore.

File eksternal memuat properti `storeFile`, `storePassword`, `keyAlias`, dan `keyPassword`. `storeFile` boleh absolut atau relatif terhadap lokasi file properties eksternal. Pada Windows, ikuti aturan escape path properties pada dokumentasi Flutter. Keystore dan properti tetap berada di luar source yang dilacak Git; jangan menyalin nilainya ke README, perintah CLI, log, `--dart-define`, atau percakapan.

Contoh menetapkan path lokal, bukan nilai secret:

```powershell
$env:ANDROID_KEY_PROPERTIES = 'C:\private\campus-notify\key.properties'
flutter build appbundle --release
```

Jika path eksternal disetel tetapi file, keystore, atau properti wajib tidak tersedia, Gradle gagal tanpa mengganti signing ke debug. Bila environment tersebut tidak disetel, build secara eksplisit merupakan kandidat internal dengan debug signing. Status ini dicatat pada receipt dan tidak boleh dianggap sebagai signing produksi.

CI publik tidak menerima `ANDROID_KEY_PROPERTIES` atau secret produksi. Untuk signing produksi melalui otomasi, gunakan workflow rilis terpisah, source tepercaya, environment GitHub terproteksi, dan secrets yang diinjeksi hanya pada langkah signing. Jangan memberikan keystore produksi pada workflow pull request atau menyimpannya dalam cache/artefak.

## Pemeriksaan manual sebelum rilis

Kandidat tetap menunggu verifikasi upload certificate/keystore, application ID dan Firebase final, version code yang belum pernah diunggah, endpoint serta autentikasi produksi, izin aplikasi, dan pengujian pada perangkat nyata. Nilai kompilasi aplikasi dapat diekstrak sehingga hanya konfigurasi publik yang boleh melewati `--dart-define`. Unit/widget test serta build release tidak menggantikan pemeriksaan ini.

Belum ada publikasi atau pengiriman ke Play Store. Tidak menjalankan emulator.

## Firebase dan monitoring

Pemeriksaan menemukan konfigurasi Android yang menunjuk project berbeda dari opsi Dart, serta opsi Android yang belum tersedia. Konfigurasi sekarang memakai satu project Firebase, `campus-notify-cc71e`, untuk Android (`com.example.campus_notify`) dan Web. Platform Apple, Windows, dan Linux belum dikonfigurasi untuk menjalankan aplikasi ini dengan Firebase.

Paket `firebase_crashlytics: ^5.4.1` dan `firebase_analytics: ^12.6.1` sudah tercantum dalam `pubspec.yaml` dan lockfile. Perintah konfigurasi berikut **sudah berhasil dijalankan**, memakai aplikasi yang telah terdaftar pada project tersebut:

```powershell
flutterfire configure --yes --project=campus-notify-cc71e --platforms=android,web --android-package-name=com.example.campus_notify --web-app-id=1:885732918471:web:2413476198f8681f82eae2 --out=lib/firebase_options.dart
```

Hasilnya meliputi `lib/firebase_options.dart`, `android/app/google-services.json`, `firebase.json`, dan konfigurasi service worker Web. Mengikuti [panduan FlutterFire](https://firebase.google.com/docs/flutter/setup), konfigurasi platform diselesaikan sebelum inisialisasi; ulangi konfigurasi bila menambah platform atau layanan. Nilai konfigurasi klien Firebase adalah identitas publik aplikasi, bukan service account atau kredensial privat.

Plugin Gradle `com.google.firebase.crashlytics` diterapkan pada app dengan versi `3.0.8` di `android/settings.gradle.kts`; Google Services memakai `4.4.2`. Konfigurasi mengikuti [panduan Android Crashlytics](https://firebase.google.com/docs/crashlytics/android/get-started). Tidak menambahkan dependency native Firebase secara terpisah dari paket Flutter.

Pada `lib/main.dart`, `await Firebase.initializeApp(...)` selesai sebelum `configureCrashlyticsHandlers` dipanggil. File mengimpor `dart:ui` untuk `PlatformDispatcher`. Handler framework meneruskan error ke `recordFlutterFatalError`; handler error async meneruskan error dan stack dengan `fatal: true`, lalu mengembalikan `true`. Crashlytics dibatasi ke platform native yang didukung plugin; Web memakai Analytics tanpa memanggil Crashlytics. Urutan dan handler mengikuti [panduan Crashlytics Flutter](https://firebase.google.com/docs/crashlytics/flutter/get-started).

### Event untuk evaluasi beta

Tombol **Kirim feedback beta** pada Home meminta tester memilih kategori hasil alur utama. Pilihan langsung dicatat sebagai event Analytics, tanpa formulir bebas atau backend pengiriman laporan tambahan. Event baru dipanggil setelah kategori dipilih; membuka dialog atau menekan Batal tidak menghasilkan event.

| Event | Arti | Parameter yang diizinkan |
| --- | --- | --- |
| `beta_feedback_sent` | Tester mengirim kategori evaluasi alur utama melalui Home. | `screen_name`: selalu `home`; `outcome`: hanya `success` (alur berjalan baik) atau `issue` (ada kendala). |
| `monitoring_setup_check` | Penanda dari smoke test perangkat, bukan aktivitas pengguna normal. | `source`: selalu `internal_test`. |

`BetaFeedbackAnalytics` menerima enum kategori, sehingga isi formulir, email, token, ID akun, ID catatan, dan pengenal pribadi tidak menjadi parameter event. Tidak memanggil `setUserId`. Observer navigasi memakai nama route tetap (`login`, `home`, `chat`, `announcement`), bukan ID pengumuman. Ini membatasi data kustom aplikasi; metadata yang dikumpulkan SDK secara otomatis tetap perlu ditinjau dalam kebijakan privasi dan persetujuan pengumpulan sebelum produksi. Arti event/parameter mengikuti mekanisme [custom event Analytics](https://firebase.google.com/docs/analytics/events?platform=flutter).

Pesan sukses berbunyi **Feedback dicatat untuk dikirim**: selesainya pemanggilan SDK belum membuktikan penerimaan dashboard. Tombol dinonaktifkan selama pengiriman; kegagalan SDK menampilkan pesan coba lagi dan tidak menampilkan pesan sukses.

### Verifikasi dan bukti yang masih diperlukan

Unit/widget test menggunakan fake Analytics dan Crashlytics, tanpa jaringan. Test memeriksa kategori/payload yang tepat, Batal tanpa event, pencegahan ketukan ganda, kegagalan SDK, kedua handler fatal, serta kesesuaian konfigurasi Android dan Dart. Fake tidak membuktikan koneksi ke server Firebase.

Hasil lokal pada 2 Desember 2026, memakai Flutter `3.47.5` dan Dart `3.13.4`:

| Pemeriksaan | Hasil |
| --- | --- |
| `flutterfire configure ...` | Lulus, konfigurasi Android dan Web dibuat dari project yang sama. |
| `dart format --output=none --set-exit-if-changed .` | Lulus, 57 file diperiksa, 0 perubahan. Formatter dijalankan langsung dari SDK Dart yang sama. |
| `flutter analyze --fatal-infos` | Lulus, `No issues found`. |
| `flutter test --reporter expanded` | Lulus, **54 test**. Fake Analytics pada percobaan awal kurang parameter `items`; signature diperbaiki dan suite dijalankan ulang sampai lulus. |
| `flutter build appbundle --release` | **Gagal** pada commit `2f415cf4348a75db14e6c580fd1fdd23dc5fde29`: drive C: kehabisan ruang saat Gradle menulis cache dan output R8. AAB belum berhasil dibuat. |

Kelulusan lokal ini belum merupakan bukti CI pada Flutter `3.50.1`. Commit yang memuat hasil pemeriksaan dapat dilihat dengan `git log -1 --format=fuller -- 14-week-14-deploy-monitoring` dari root repository; receipt rilis mencatat commit pembuat AAB setelah tool persiapan dijalankan.

Build native memperingatkan bahwa versi plugin `firebase_analytics`, `firebase_core`, dan `firebase_crashlytics` masih menerapkan Kotlin Gradle Plugin. Kompatibilitas Built-in Kotlin perlu diperiksa saat meningkatkan Flutter berikutnya; jangan mengabaikan validasi dependency untuk menutupi masalah ini.

Percobaan build pertama gagal di `compileReleaseJavaWithJavac`: registrant generated memuat `IntegrationTestPlugin`, sedangkan dependency test dikecualikan dari build release. Saat itu test dan build dijalankan bersamaan pada folder yang sama. Pemeriksaan berikutnya dijalankan berurutan agar registrasi plugin tidak saling ditimpa. Jangan mengedit `GeneratedPluginRegistrant.java` atau menghapus pengujian untuk mengatasi kondisi ini; file tersebut dibuat ulang oleh Flutter dan diabaikan Git.

Build ulang dijalankan sendiri dari source Week 14 yang sudah bersih pada commit `2f415cf4348a75db14e6c580fd1fdd23dc5fde29`. Registrant release sudah tidak memuat plugin test dan proses mencapai optimasi R8, tetapi akhirnya gagal pada `mergeReleaseNativeLibs`, penyimpanan cache `minifyReleaseWithR8`, serta registry daemon Gradle dengan pesan **There is not enough space on the disk**. Pemeriksaan sesudah kegagalan menunjukkan C: memiliki **0 GB** ruang kosong. Cache terkait berada di `%USERPROFILE%\.gradle`; ruang kosong di drive project E: tidak otomatis menyediakan ruang untuk cache pada C:.

**Temuan belum selesai:** sediakan ruang untuk cache Gradle dan direktori sementara, lalu ulangi build AAB pada source yang tercatat. Hasil build ini belum dapat dipakai sebagai kandidat distribusi, belum memiliki receipt AAB sukses, dan belum menjadi bukti kelulusan CI. Kelulusan format, analisis, dan 54 test tetap tercatat terpisah dari kegagalan build tersebut.

`flutter devices` pada 2 Desember 2026 hanya menemukan Windows, Chrome, dan Edge. **Belum ada HP Android yang terhubung; smoke test perangkat dan verifikasi dashboard Crashlytics/Analytics belum dijalankan.** Tidak menjalankan emulator. Status ini masih menjadi pekerjaan yang belum selesai, meskipun pemeriksaan lokal lulus.

Pastikan Crashlytics dapat dibuka untuk aplikasi yang dipilih dan integrasi Google Analytics aktif pada pengaturan project Firebase. Status layanan di console belum diverifikasi hanya dengan menjalankan FlutterFire. Setelah HP Android tersambung dengan USB debugging dan akses jaringan, jalankan dari `campus_notify`:

```powershell
flutter devices
flutter test integration_test/firebase_monitoring_test.dart -d <device_id>
```

Smoke test mengantrekan nonfatal error `WEEK14_FIREBASE_SETUP_CHECK` dengan alasan `week14_setup_verification` dan event `monitoring_setup_check`. Buka ulang aplikasi bila diperlukan untuk mengirim laporan, lalu buka dashboard project `campus-notify-cc71e`, pilih aplikasi Android yang sesuai, dan periksa filter **Non-fatal** serta versi native **1.0.1 (3)**. Bila laporan belum muncul, ikuti diagnosis pengiriman pada dokumentasi Crashlytics; test yang lulus sendiri belum cukup. Tidak ada crash paksa pada startup aplikasi normal.

Untuk [Analytics DebugView](https://firebase.google.com/docs/analytics/debugview), aktifkan debug hanya pada perangkat pengujian:

```powershell
adb shell setprop debug.firebase.analytics.app com.example.campus_notify
```

Kirim pilihan dari Home dan cocokkan `beta_feedback_sent`, `screen_name=home`, serta `outcome` dengan pilihan tester. Setelah selesai, nonaktifkan dengan `adb shell setprop debug.firebase.analytics.app .none.`. Catat waktu, commit terpasang (`git rev-parse HEAD`), versi/build, perangkat/OS, langkah, hasil aktual, dan tangkapan layar dashboard yang sudah disamarkan. Jangan lampirkan kredensial, email tester, token, atau data pribadi. Bukti dashboard belum tersedia pada commit ini.
