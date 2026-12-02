# Week 14 · Deploy dan Monitoring

Praktikum ini menyiapkan kandidat internal **Campus Notify `1.0.1+3`** dari project Week 13. [Catatan rilis](RELEASE_NOTES.md) memuat perubahan dan batasan. Kode berada di [campus_notify](campus_notify/README.md).

Keputusan evaluasi terbaru: **HOLD, jangan perluas distribusi** sampai build kandidat, pengujian perangkat, dan bukti telemetry terpenuhi. Lihat [evaluasi telemetry dan keputusan rilis](#menguji-telemetry-dan-mengambil-keputusan-rilis) beserta temuan yang masih terbuka.

[Laporan rilis beta](campus_notify/docs/release-report.md) mencatat versi/commit, hasil pemeriksaan, status AAB/distribusi/perangkat/dashboard, demonstrasi alternatif, temuan/dampak, penggunaan AI, serta tindak lanjut. [Refleksi praktikum](#refleksi-praktikum-rilis-beta) dijawab pada README ini.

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

Hasil pemeriksaan setup awal pada 2 Desember 2026, memakai Flutter `3.47.5` dan Dart `3.13.4` (implementasi `2f415cf`; hasil lanjutan telemetry dicatat terpisah di bawah):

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

## Menguji telemetry dan mengambil keputusan rilis

### Hasil dan keputusan saat ini

**Keputusan: HOLD, jangan perluas distribusi kandidat `1.0.1+3`.** Penanggung jawab tindak lanjut adalah pemilik project/pelaksana praktikum. Ini adalah keputusan kesiapan kandidat dalam repository; belum ada tindakan penghentian track di Play Console atau pengiriman kepada tester.

| Temuan | Bukti yang tersedia | Tindak lanjut / status |
| --- | --- | --- |
| `ENV-01`: build kandidat belum berhasil | Build AAB commit `2f415cf` gagal karena ruang C: habis. Pemeriksaan lanjutan pada 2 Desember 2026 menemukan sekitar 0,13 GB di C: dan 38,86 GB di E:. | Sediakan ruang cache/TEMP, ulangi build dan catat commit serta hash artefak. Terbuka. |
| `TEL-01`: pengiriman telemetry perangkat belum terbukti | `flutter devices` hanya menemukan Windows, Chrome, Edge. Android belum terhubung. | Hubungkan HP uji, jalankan probe, cocokkan dashboard dengan bukti instalasi. Terbuka. |
| `OBS-01`: data stabilitas/tester belum tersedia | Belum ada pengamatan dashboard atau laporan instalasi yang dapat dipakai pada evaluasi ini. | Isi bukti dan perbandingan metrik; nilai yang belum diketahui tetap `belum tersedia`, bukan 0 atau 100%. Terbuka. |

Belum ada bug runtime pengguna yang berhasil direproduksi pada evaluasi ini. Kegagalan build karena penyimpanan bukan bukti adanya crash pada perangkat. Versi perbaikan kompatibel berikutnya direncanakan `1.0.2+4` bila diperlukan perubahan kode; memperbaiki lingkungan build saja belum mengharuskan mengganti versi kandidat yang belum diunggah. Setiap unggahan baru tetap memakai build number yang lebih tinggi.

### Build uji dan pemeriksaan penerimaan

Entry khusus [main_telemetry_test.dart](campus_notify/lib/main_telemetry_test.dart) menyediakan tombol pengiriman event dan satu non-fatal buatan, serta tombol crash fatal dengan konfirmasi. Entry hanya berjalan pada Android dalam debug/profile setelah opt-in `TELEMETRY_TEST_DEVICE=true`; startup dalam mode release ditolak. Aplikasi normal dan workflow kandidat tetap menggunakan `lib/main.dart`; probe tidak berjalan otomatis ketika aplikasi dibuka. Target uji ini tidak untuk distribusi kepada pengguna.

Sesudah ruang penyimpanan mencukupi dan HP Android uji tersambung, jalankan dari `campus_notify` dengan ID perangkat sebenarnya:

```powershell
git rev-parse HEAD
flutter devices
adb -s <device_id> shell setprop debug.firebase.analytics.app com.example.campus_notify
flutter run --profile -d <device_id> -t lib/main_telemetry_test.dart --dart-define=TELEMETRY_TEST_DEVICE=true
```

Tekan **Kirim event dan satu non-fatal uji** satu kali. Probe bersama pada `lib/services/telemetry_probe.dart` memanggil SDK berurutan: event `monitoring_setup_check` (`source=internal_test`), satu `StateError` dengan marker `WEEK14_FIREBASE_SETUP_CHECK`, `fatal=false`, stack trace lokal, lalu permintaan pengiriman laporan. Tidak ada token, URL, email, ID pengguna, isi formulir, atau custom key berisi data tester. Kegagalan SDK ditampilkan sebagai pesan umum. Berhasilnya pemanggilan SDK tidak menjadi bukti bahwa server telah menerima data.

Alternatif otomatis khusus non-fatal:

```powershell
flutter test integration_test/firebase_monitoring_test.dart -d <device_id>
```

Percobaan lokal memakai selector `-d android` untuk menemukan HP tanpa menjalankan emulator. Status aktual percobaan dan pemeriksaan kode dicatat di bagian hasil lanjutan di bawah. Tidak ada pengiriman yang diklaim dari fake test.

Pada project `campus-notify-cc71e`, pilih aplikasi Android `com.example.campus_notify`. Cocokkan event di [Analytics DebugView](https://firebase.google.com/docs/analytics/debugview) dan error di dashboard Crashlytics: versi **1.0.1 (3)**, waktu/zona waktu, jenis perangkat/versi OS, tipe non-fatal, marker tetap, dan stack yang mengarah ke `TelemetryProbe.send`. Periksa juga logs/breadcrumbs/custom keys yang otomatis terlampir. Bila tampak data sensitif, tahan pengumpulan/distribusi, batasi akses bukti, dan tangani bersama pemilik project sebelum menyalin laporan. Jangan membagikan screenshot mentah.

Tunggu pemrosesan dan buka ulang aplikasi untuk memberi kesempatan laporan terkirim. Jika setelah sekitar lima menit laporan uji masih belum tampak, gunakan langkah diagnosis pada [panduan uji Crashlytics resmi](https://firebase.google.com/docs/crashlytics/flutter/test-implementation). Catat `belum diterima` bila belum ada laporan; jangan mengasumsikan test lokal membuktikan ingestion. Setelah pengujian, nonaktifkan debug Analytics:

```powershell
adb -s <device_id> shell setprop debug.firebase.analytics.app .none.
```

Untuk event produk `beta_feedback_sent`, gunakan aplikasi normal setelah endpoint/login internal berfungsi, pilih kategori dari Home, lalu cocokkan `screen_name=home` dan `outcome` dengan pilihan. Event probe sintetis dipisahkan dari evaluasi feedback produk. Trafik DebugView dan crash buatan harus ditandai/dikecualikan dari pembandingan stabilitas pengguna nyata.

### Uji fatal hanya pada perangkat uji

Ikuti [panduan uji resmi Flutter](https://firebase.google.com/docs/crashlytics/flutter/test-implementation). Tombol fatal pada entry uji memakai [API `FirebaseCrashlytics.crash()`](https://pub.dev/documentation/firebase_crashlytics/latest/firebase_crashlytics/FirebaseCrashlytics/crash.html), yang sengaja menutup proses native. Setelah mengonfirmasi dan memicu crash, buka ulang aplikasi dari launcher perangkat untuk mengirim laporan. Tidak ada fatal crash yang dijalankan pada pekerjaan ini.

Dokumentasi API menjelaskan bahwa metode native ini tidak menyertakan stack trace dan laporan dikirim pada startup berikutnya. Karena itu jangan menandai stack Dart fatal sebagai sudah diverifikasi melalui tombol tersebut. Stack Dart diverifikasi pada non-fatal `TelemetryProbe.send`; untuk menguji exception Flutter yang dicatat sebagai fatal, gunakan contoh tombol pelempar exception dalam panduan resmi pada build/perangkat uji terpisah, lalu cocokkan handler dan stack yang diterima. Jangan menambah crash pada startup atau menjadikan crash test syarat pada CI biasa.

### Pantau, reproduksi, dan triage

Gunakan [template bukti dan triage](campus_notify/docs/telemetry-evidence.template.md). Simpan salinan yang diisi beserta bukti tersamarkan pada penyimpanan privat, misalnya `releases/telemetry/`, dengan akses reviewer/tester yang berwenang.

Bandingkan baseline dan kandidat pada jendela waktu, zona waktu, track, serta cohort tester yang sebanding. Catat versi/build dan commit, crash-free users **dan** sessions, jumlah pengguna/sesi sebagai denominator, issue baru/regresi, pengguna terdampak per issue, frekuensi kejadian, model/OS, serta laporan tester. Pisahkan crash buatan dan non-fatal dari metrik crash fatal. [Metrik crash-free Firebase](https://firebase.google.com/docs/crashlytics/crash-free-metrics) dihitung untuk fatal; angka tinggi belum membuktikan tidak ada kegagalan non-fatal atau bug alur utama. Sampel kecil atau telemetry yang belum masuk tidak cukup untuk menyetujui rilis.

Untuk tiap issue: tulis hipotesis, simpan frame stack yang relevan, reproduksi pada versi/perangkat yang sesuai dengan data sintetis, bandingkan hasil aktual dengan yang diharapkan, lalu cocokkan frame dengan kode dan test regresi. Bila belum berhasil direproduksi, statusnya `belum terkonfirmasi`; korelasi agregat saja tidak menentukan akar masalah. Prioritas ditentukan dampak: masalah kehilangan data, keamanan, crash berulang, atau alur utama yang terblokir menghentikan perluasan walaupun metrik agregat terlihat baik.

Keputusan **GO** hanya dapat ditinjau setelah build/instalasi, penerimaan telemetry dengan versi dan stack yang cocok, pemeriksaan privasi, serta alur utama pada perangkat terbukti; issue penghambat harus ditangani dan kriteria sampel/periode pengamatan disepakati pemilik project. Kriteria numerik belum ditetapkan pada evaluasi ini. Tidak mengarang ambang atau menandatangani persetujuan atas nama dosen/reviewer.

### Penghentian dan pemulihan distribusi

Jika issue kritis muncul setelah distribusi, pemilik rilis mencatat alasan, bukti tersamarkan, versi/commit/track terdampak, cakupan dampak, waktu, penanggung jawab, keputusan, dan target versi perbaikan sebelum menambah tester atau mempromosikan kandidat.

Untuk track yang mendukung staged rollout, gunakan [prosedur halt resmi Play Console](https://support.google.com/googleplay/android-developer/answer/6346149); halt tidak menghapus aplikasi yang telah terpasang. Fitur [halt untuk rilis 100%](https://support.google.com/googleplay/android-developer/answer/16285429) memiliki batasan, termasuk tidak berlaku pada internal testing dan rilis pertama track. Untuk internal testing, hentikan perluasan/promosi, gunakan kontrol pengujian yang tersedia pada Console, beri arahan melalui kanal privat kepada tester yang berwenang, dan siapkan rilis pengganti; jangan mengasumsikan tombol rollback tersedia atau downgrade otomatis berhasil. Pemulihan dapat memakai source terakhir yang telah tervalidasi dengan build number baru yang lebih tinggi. Periksa kompatibilitas data/migrasi dan instalasi sebelum mengunggah.

Untuk menjeda pengujian internal, pemilik Console mengikuti [prosedur End a test](https://support.google.com/googleplay/android-developer/answer/9845334): buka **Test and release > Testing > Internal testing**, pilih **Manage track** bila ditampilkan, lalu **Pause track**. Pengujian yang dijeda menghentikan update tester; aplikasi yang sudah terpasang tetap ada. Catat hasil aktual dan waktu tindakan, bukan hanya rencana. Untuk staged rollout yang sesuai, jalurnya **Releases > Manage rollout > Halt rollout** pada rilis terdampak.

Setelah perbaikan, ulangi reproduksi, test regresi, build, instalasi, dan observasi pada cohort terbatas. Catat siapa yang menyetujui kelanjutan dan bukti yang mendasarinya. Tidak ada aksi Console, pembagian tautan, atau pemberitahuan tester yang telah dilakukan dari repository ini.

### AI dan log yang boleh dibagikan

Belum ada log perangkat nyata yang dianalisis dengan AI pada evaluasi ini. Sebelum mengirim log, buat salinan minimal yang sudah ditinjau manusia. Hapus token/Bearer header, cookie, password, API key privat, email, ID pengguna/perangkat/instalasi, URL privat beserta query, payload request/response, isi formulir/chat/catatan, dan path lokal berisi identitas. Periksa pula breadcrumbs, custom keys, screenshot, serta exception message; menghapus satu pola token saja tidak menjamin aman. Raw log dan bukti privat tetap di luar Git.

Pertahankan hanya konteks yang diperlukan: versi/build/commit, platform dan versi OS umum, kategori error, penanda sintetis, frame package aplikasi/SDK yang aman, langkah reproduksi memakai data sintetis, dan hasil yang diharapkan/aktual. Bila tidak yakin suatu nilai aman, keluarkan dari salinan dan catat bahwa konteks tersebut disamarkan. Jangan menggunakan service account atau kredensial produksi untuk meminta AI membaca dashboard.

Contoh prompt setelah penyamaran, bukan bukti bug nyata:

```text
Ini ringkasan sintetis yang telah diperiksa, bukan log mentah:
versi/build: 1.0.1+3; platform: Android; OS: <versi umum>
commit: <commit build>; error: StateError WEEK14_FIREBASE_SETUP_CHECK
frame aman: package:campus_notify/services/telemetry_probe.dart, TelemetryProbe.send
reproduksi: buka entry uji, tekan kirim sekali
expected: satu event dan satu laporan non-fatal teramati di dashboard
actual: <isi hanya hasil yang benar-benar diamati; jika belum ada, tulis belum diverifikasi>

Berikan beberapa hipotesis, bukti pendukung/yang masih kurang,
dan langkah reproduksi/pemeriksaan untuk membedakannya.
Jangan menganggap korelasi sebagai akar masalah atau mengarang data dashboard.
Usulkan pemeriksaan kode, test, dan perangkat untuk memvalidasi tiap hipotesis.
```

Keluaran AI adalah hipotesis. Cocokkan dengan kode pada commit yang sama, hasil test, reproduksi perangkat, dan stack dashboard sebelum menyimpulkan atau mengubah keputusan HOLD.

### Hasil pelaksanaan lanjutan

Pemeriksaan lokal pada 2 Desember 2026 menggunakan Flutter `3.47.5` / Dart `3.13.4`, tanpa emulator. Paket dan lockfile tidak berubah. `TEMP` dan `TMP` untuk perintah Flutter diarahkan sementara ke `releases/telemetry-local-tmp` di E: yang diabaikan Git; pengaturan sistem tidak diganti.

| Perintah / kegiatan | Hasil aktual |
| --- | --- |
| `dart format --output=none --set-exit-if-changed .` | Exit 0; 60 file, 0 perubahan. |
| `flutter analyze --fatal-infos --no-pub` | Exit 0; `No issues found`. |
| `flutter test --no-pub --reporter expanded` | Exit 0; **58 test lulus**, termasuk 4 test baru probe. |
| `flutter test integration_test/firebase_monitoring_test.dart -d android` | Exit 1; `No supported devices found with name or id matching 'android'`. Test belum dijalankan pada perangkat. |
| Build/run entry profile pada HP, penerimaan event/non-fatal di dashboard | Belum dijalankan; HP belum terhubung dan ruang C: sangat terbatas. |
| Crash fatal perangkat, validasi versi/model/OS/stack dashboard, pemeriksaan isi laporan | Belum dilakukan. |
| Perbandingan stabilitas, reproduksi issue pengguna, aksi Console, persetujuan GO | Belum tersedia / belum dilakukan; keputusan tetap HOLD. |

Test baru memeriksa payload tetap, tepat satu pemanggilan non-fatal dengan stack dan `fatal=false`, urutan SDK, propagasi kegagalan Analytics/Crashlytics, serta penolakan startup entry uji tanpa opt-in. Pemanggilan crash native dilarang oleh fake probe. Hasil ini memeriksa perilaku lokal, bukan penerimaan server atau keberhasilan instalasi. Source dan catatan hasil disimpan melalui commit lokal repository; tidak ada bukti dashboard, angka metrik pengguna, persetujuan reviewer, atau log perangkat yang direkayasa untuk melengkapi tabel.

## Refleksi praktikum rilis beta

### Bukti apa yang diperlukan sebelum memperluas distribusi beta?

Saya membutuhkan kandidat yang dapat ditelusuri dari versi/build number ke commit, hasil pemeriksaan pada source yang sama, AAB dengan SHA-256 dan signing yang sesuai, serta bukti unggahan pada track/layanan privat. Bukti distribusi harus dilanjutkan dengan instalasi nyata: perangkat/OS, versi terpasang, langkah uji alur utama dan kegagalan penting, hasil yang diharapkan/aktual, serta laporan tester yang disamarkan. Pada Campus Notify, alur buat/buka catatan dan feedback beta perlu dibuktikan pada perangkat; test fake tidak membuktikan login/server, SQLite, atau plugin native bekerja.

Saya juga perlu melihat event Analytics dan non-fatal yang benar-benar diterima pada aplikasi, versi, dan perangkat yang tepat, termasuk stack yang cocok dengan source serta pemeriksaan privasi isi laporan. Crash-free users/sessions, jumlah pengguna/sesi, issue baru, pengguna terdampak, dan laporan tester harus dibandingkan pada periode/cohort yang sebanding. Data belum tersedia atau sampel terlalu kecil tidak boleh dianggap sebagai bukti stabilitas. Pada pekerjaan ini, bukti AAB sukses, instalasi, distribusi, dan dashboard belum tersedia; batasannya dicatat dalam [laporan rilis](campus_notify/docs/release-report.md).

### Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?

Saya menahan rilis bila bukti wajib belum lengkap, atau ada masalah keamanan, kehilangan data, crash berulang, maupun alur utama yang terblokir. Saya tidak memakai kelulusan test lokal atau persentase crash-free sebagai satu-satunya dasar. Temuan harus direproduksi pada versi/perangkat yang sesuai, dicocokkan dengan stack dan kode, lalu diuji kembali setelah diperbaiki. Hipotesis AI membantu menentukan pemeriksaan, tetapi belum membuktikan penyebab.

Keputusan saat ini **HOLD**, karena AAB belum berhasil dibuat, HP Android belum terhubung, dan telemetry/dashboard serta laporan tester belum terverifikasi. GO baru saya pertimbangkan setelah hambatan ditangani, artefak/distribusi/instalasi terlacak, uji perangkat dan review privasi lulus, serta periode dan sampel observasi disepakati pemilik project. Keputusan harus mencatat bukti, alasan, penanggung jawab, reviewer, serta target versi perbaikan. Jika masalah kritis muncul setelah distribusi, perluasan/promosi ditahan dan prosedur pause/halt sesuai track dijalankan oleh pemilik akses; aplikasi yang sudah terpasang tidak otomatis hilang atau turun versi.

### Data apa yang tidak perlu dikirim ke layanan monitoring?

Token akses/refresh/FCM, password, cookie atau header Authorization, API key privat, email, ID akun/mahasiswa, serial dan ID perangkat/instalasi, URL privat beserta query, serta payload request/response tidak diperlukan untuk menilai perilaku fitur. Isi chat, catatan, formulir feedback, kontak, dan path lokal berisi identitas juga tidak perlu menjadi event, custom key, breadcrumb, atau pesan error.

Untuk evaluasi ini, event cukup berisi nama aksi dan kategori tetap: `beta_feedback_sent` dengan `screen_name=home` serta `outcome=success`/`issue`. Probe memakai `monitoring_setup_check` dengan `source=internal_test` dan error sintetis tetap. Versi/build dan frame source yang relevan membantu diagnosis tanpa menyalin isi data pengguna. Metadata otomatis SDK tetap perlu ditinjau, dibatasi sesuai kebutuhan/persetujuan, dan tidak digandakan menjadi custom identifier. Sebelum log dipakai bersama AI, saya membuat salinan minimal yang disamarkan dan memverifikasi saran AI melalui kode, test, perangkat, serta dashboard; hasil fake lokal tidak menggantikan bukti penerimaan telemetry.
