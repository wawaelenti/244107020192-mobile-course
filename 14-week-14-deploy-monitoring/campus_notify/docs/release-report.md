# Laporan kandidat beta Campus Notify

Tanggal evaluasi: **2 Desember 2026 (Asia/Jakarta, UTC+07:00)**.

**Keputusan: HOLD — kandidat belum layak diperluas distribusinya.** Source,
konfigurasi monitoring, serta pengujian lokal tersedia. AAB, distribusi,
instalasi perangkat, dan penerimaan dashboard belum terbukti. Laporan ini
mencatat hasil yang tersedia dan demonstrasi alternatif untuk bagian yang
belum dapat dilaksanakan.

## 1. Identitas dan keterlacakan kandidat

| Item | Nilai / status |
| --- | --- |
| Aplikasi | Campus Notify, project Flutter `campus_notify` |
| Versi aplikasi / build number | `1.0.1` / `3`, dari [pubspec.yaml](../pubspec.yaml) |
| Source yang dievaluasi | `b80a4d351f78ec744d50618ce44d816676b04c49` |
| Commit implementasi Firebase dan percobaan AAB | `2f415cf4348a75db14e6c580fd1fdd23dc5fde29` |
| Commit catatan kegagalan AAB | `8e2633953d6e3b513a38233963b5d424a41bbccf` |
| Branch saat evaluasi | `feat/week14-release-candidate` |
| Toolchain pemeriksaan kode | Flutter `3.47.5`, Dart `3.13.4`; CI dikonfigurasi terpisah dengan Flutter `3.50.1` |
| Application ID / Firebase project | `com.example.campus_notify` / `campus-notify-cc71e` |
| AAB dan SHA-256 | Belum tersedia; file `build/app/outputs/bundle/release/app-release.aab` tidak ditemukan pada pemeriksaan lanjutan |
| Receipt kandidat sukses | Belum tersedia; tool persiapan kandidat belum menghasilkan receipt sukses |
| CI pada source kandidat | Belum ada bukti run Week 14 yang berhasil pada commit tersebut |
| Penanggung jawab tindak lanjut | Pemilik project/pelaksana praktikum; persetujuan dosen/reviewer belum dicatat |

Commit source di atas adalah acuan pengujian implementasi, bukan klaim bahwa
AAB telah dibangun dari commit itu. Percobaan AAB yang gagal menggunakan
`2f415cf`; hasilnya tidak dipindahkan seolah-olah milik `b80a4d3`. Penambahan
laporan/refleksi setelah evaluasi merupakan perubahan dokumentasi. Commit
laporan dapat diperiksa dari root repository:

```powershell
git log -1 --format=fuller -- 14-week-14-deploy-monitoring/campus_notify/docs/release-report.md
git show b80a4d351f78ec744d50618ce44d816676b04c49:14-week-14-deploy-monitoring/campus_notify/pubspec.yaml
```

Build number belum dinaikkan lagi karena belum ada unggahan kandidat ini yang
tercatat. Sebelum unggahan berikutnya, periksa riwayat track dan gunakan build
number lebih tinggi bila nomor tersebut sudah pernah digunakan. Rencana
perbaikan kode kompatibel berikutnya adalah `1.0.2+4`; belum diterapkan atau
diunggah.

## 2. Pemeriksaan dan hasil uji

| Pemeriksaan | Hasil nyata | Cakupan / keterbatasan |
| --- | --- | --- |
| Format pada source `b80a4d3` | Exit 0; 60 file, 0 perubahan | `dart format --output=none --set-exit-if-changed .` |
| Analisis pada source `b80a4d3` | Exit 0; `No issues found` | `flutter analyze --fatal-infos --no-pub` |
| Unit/widget pada source `b80a4d3` | Exit 0; **58 test lulus** | `flutter test --no-pub --reporter expanded`; fake, tanpa emulator/perangkat |
| Build AAB pada `2f415cf` | Gagal | Cache Gradle dan output R8 tidak dapat ditulis karena C: kehabisan ruang |
| Smoke test Android | Exit 1 | `flutter test integration_test/firebase_monitoring_test.dart -d android`: tidak ada perangkat yang cocok |
| Pemeriksaan perangkat lanjutan | Hanya Windows, Chrome, Edge | HP Android belum terhubung; tidak memulai emulator |
| Pemeriksaan ruang lanjutan | C: sekitar **0,15 GB**, E: sekitar **38,86 GB** | Cache Gradle masih berada di C:, sehingga ruang E: tidak otomatis menyelesaikan hambatan |
| Uji instalasi dan alur utama pada HP | Belum dilakukan | Tidak dapat disimpulkan dari kelulusan widget test |

Hasil 58 test berasal dari tahap implementasi sebelumnya yang tercatat pada
[README Week 14](../../README.md#hasil-pelaksanaan-lanjutan). Source Dart,
pubspec, dan lockfile tidak diubah untuk penyusunan laporan ini; hasil tersebut
tidak diklaim sebagai pemeriksaan CI atau instalasi baru.

Kegagalan build awal juga pernah menunjukkan registrasi `IntegrationTestPlugin`
pada build release saat test dan build dijalankan bersamaan. Build ulang
dijalankan berurutan, tidak lagi memuat registrasi plugin test, dan mencapai
optimasi R8, lalu gagal karena disk penuh. Ini mendukung diagnosis masalah
lingkungan build; belum membuktikan bahwa seluruh integrasi native benar.

## 3. Bukti distribusi dan akses layanan

| Bukti yang diperlukan | Status pada pekerjaan ini |
| --- | --- |
| Release ID/track di Play Console atau Firebase App Distribution | Belum tersedia; belum ada unggahan/distribusi yang dilakukan |
| Versi/build dan hash artefak pada layanan | Belum tersedia karena AAB belum berhasil dibuat |
| Tautan opt-in/unduhan privat dan daftar tester yang berwenang | Belum ditentukan/dibagikan; tidak dicantumkan tautan atau email contoh sebagai bukti |
| Penerimaan undangan, unduhan, dan instalasi | Belum ada bukti |
| Perangkat/model/OS dan hasil alur utama | Belum ada bukti perangkat |
| Hak upload, signing, serta persetujuan pemilik layanan | Belum diverifikasi untuk distribusi kandidat ini |

Firebase CLI terpasang dan FlutterFire sebelumnya berhasil mengonfigurasi
aplikasi Android/Web. Bantuan CLI juga menyediakan App Distribution. Hal ini
tidak membuktikan hak upload, akses Play Console, integrasi Google Play,
persetujuan tester, atau keberhasilan distribusi. Tidak ada kesalahan izin
layanan yang diamati yang dapat dipakai untuk menyatakan akun pasti ditolak;
status akses distribusi tetap **belum diverifikasi**.

Saat ini penghambat yang dapat dibuktikan adalah artefak belum tersedia dan
HP uji belum terhubung. Konfigurasi release default masih memakai debug signing
internal bila `ANDROID_KEY_PROPERTIES` tidak disediakan. Keystore/upload
certificate dan application ID final perlu ditinjau sebelum Play Console;
keystore/password tidak dimasukkan ke repository atau laporan.

Distribusi AAB melalui Firebase App Distribution memerlukan aplikasi Firebase
yang ditautkan ke aplikasi Google Play, beserta akses yang sesuai. Untuk APK,
Firebase menyediakan jalur distribusi tersendiri; APK privat dapat menjadi
demonstrasi alternatif yang disetujui pengajar, tetapi tidak menggantikan bukti
AAB bila tugas tetap mewajibkannya. Ikuti [panduan AAB Firebase](https://firebase.google.com/docs/app-distribution/android/distribute-cli?apptype=aab)
atau [panduan APK Firebase](https://firebase.google.com/docs/app-distribution/android/distribute-cli).

## 4. Demonstrasi alternatif lokal

Alternatif yang tersedia adalah pengujian dengan fake dan widget, menggunakan
data sintetis. Jalur ini tidak memerlukan layanan distribusi, akun tester,
jaringan Firebase, ataupun perangkat Android. Perintah demonstrasi:

```powershell
cd 14-week-14-deploy-monitoring/campus_notify
flutter test --no-pub --reporter expanded test/app_flow_test.dart test/beta_feedback_test.dart test/telemetry_probe_test.dart
```

Pada pelaksanaan lokal, `TEMP`/`TMP` diarahkan sementara ke
`14-week-14-deploy-monitoring/releases/telemetry-local-tmp` di E: yang diabaikan
Git. Output mengganti path absolut project dengan `<PROJECT>` sebelum
ditampilkan. Demonstrasi ini benar-benar dijalankan pada 2 Desember 2026:
**exit 0, 10 test lulus** (1 alur catatan, 5 feedback beta, 4 probe telemetry).
Potongan keluaran aktual:

```text
00:33 +9: <PROJECT>/test/telemetry_probe_test.dart: Telemetry probe test entry rejects startup without the test-device opt-in
00:33 +10: All tests passed!
```

Sepuluh test ini merupakan bagian dari suite 58 test yang sudah lulus pada
tahap sebelumnya, bukan tambahan sepuluh test baru. Format/analisis dan suite
penuh tidak diulang untuk perubahan dokumentasi ini; demonstrasi terarah diulang
untuk memberikan bukti alternatif lokal yang aktual.

| Skenario | Bukti yang diberikan demonstrasi | Yang belum dibuktikan |
| --- | --- | --- |
| Buat dan buka catatan dari beranda | Widget dan repository fake bekerja dalam satu alur lokal | SQLite/perizinan native, instalasi, data pengguna nyata |
| Feedback beta berhasil, dibatalkan, atau SDK gagal | Payload tetap; Batal tidak mengirim; pengiriman tertunda memblokir ketukan ulang; kegagalan ditampilkan | Penerimaan Analytics dan alur login/server internal |
| Probe telemetry | Satu pemanggilan non-fatal dengan stack dan `fatal=false`, event tetap, urutan SDK, kegagalan SDK diteruskan | Pengiriman jaringan, ingestion dashboard, versi/model/OS laporan server |
| Entry uji tanpa opt-in | Startup ditolak sebelum Firebase diinisialisasi | Keberhasilan crash native pada HP uji |

Tidak membuat screenshot dashboard, tautan undangan, tester, data crash-free,
atau laporan instalasi sebagai pengganti bukti. Template kosong pada
[telemetry-evidence.template.md](telemetry-evidence.template.md) adalah formulir
untuk pengujian selanjutnya, bukan hasil distribusi yang sudah dilakukan.

## 5. Konfigurasi monitoring dan status verifikasi

Konfigurasi dan kode tersedia pada [main.dart](../lib/main.dart),
[telemetry_probe.dart](../lib/services/telemetry_probe.dart),
[beta_feedback_analytics.dart](../lib/services/beta_feedback_analytics.dart), serta
[entry uji khusus](../lib/main_telemetry_test.dart). Inisialisasi Firebase selesai
sebelum handler error framework/async dipasang. Konfigurasi Android dan opsi
Dart diuji agar mengarah ke aplikasi/project yang sama.

| Sinyal | Data kustom yang direncanakan | Bukti saat ini |
| --- | --- | --- |
| `beta_feedback_sent` | `screen_name=home`, `outcome=success` atau `issue` | Kode dan fake/widget test; dashboard belum diverifikasi |
| `monitoring_setup_check` | `source=internal_test` | Probe sintetis dan fake test; belum dipicu pada HP |
| Non-fatal `WEEK14_FIREBASE_SETUP_CHECK` | Alasan tetap `week14_setup_verification`, stack, `fatal=false` | Fake test; laporan server belum tersedia |
| Fatal opsional | Crash native melalui entry debug/profile dengan opt-in dan konfirmasi | Belum dijalankan; bukan bagian aplikasi normal |

Tidak mengirim isi feedback, catatan/chat, email, token, ID akun, atau URL privat
sebagai parameter event. Metadata otomatis SDK dan isi laporan aktual masih
memerlukan pemeriksaan privasi pada dashboard. Tidak menyimpulkan bahwa seluruh
laporan pasti bebas data pribadi hanya dari payload kustom.

Verifikasi dashboard harus mencocokkan aplikasi, versi `1.0.1 (3)`, waktu,
perangkat/OS, event/parameter, kategori non-fatal, marker, dan stack
`TelemetryProbe.send`, serta meninjau breadcrumbs/custom keys. Untuk crash
native uji, catat keterbatasan stack yang dijelaskan SDK dan buka ulang aplikasi
untuk mengirim laporan. [Panduan pengujian perangkat dan diagnosis](../../README.md#build-uji-dan-pemeriksaan-penerimaan)
sudah tersedia; belum ada screenshot atau metrik dashboard yang dapat dilampirkan.

## 6. Temuan, dampak, dan keputusan

| ID | Temuan dan dasar bukti | Dampak | Tindakan / penanggung jawab |
| --- | --- | --- | --- |
| `ENV-01` | Build gagal dengan `There is not enough space on the disk`; C: masih hampir penuh | AAB dan receipt kandidat belum tersedia | Pemilik project: sediakan ruang cache/TEMP, ulangi pemeriksaan/build |
| `TEL-01` | HP Android tidak terdeteksi | Instalasi, stack, versi, serta ingestion tidak dapat diverifikasi | Pelaksana praktikum: hubungkan HP uji dan isi bukti tersamarkan |
| `DIST-01` | Artefak, akses upload, kelompok tester, dan bukti distribusi belum lengkap | Tidak ada dasar untuk menyatakan beta sudah diterima tester | Pemilik rilis/Console: validasi akses, signing, saluran privat, dan release ID |
| `OBS-01` | Crash-free users/sessions, denominator, issue baru, pengguna terdampak, dan laporan tester belum tersedia | Stabilitas kandidat belum dapat dibandingkan dengan baseline | Pemilik project: observasi cohort/periode yang disepakati dan reproduksi issue |
| `CFG-01` | Application ID/endpoint masih contoh; signing default internal | Login/server dan kesiapan Play belum terbukti; alur fake tidak mencukupi | Pemilik project: validasi konfigurasi serta sertifikat sebelum distribusi |

**HOLD** berlaku untuk perluasan distribusi dan promosi kandidat. Belum ada
bug runtime pengguna yang berhasil direproduksi; penyimpanan penuh adalah
masalah build, bukan bukti crash aplikasi pengguna. Angka crash-free tidak
diisi 100% ketika data belum tersedia. Tidak ada tindakan pause/halt/rollback
track yang diklaim telah dilakukan.

GO baru dapat ditinjau setelah artefak yang terlacak dan signing benar,
distribusi privat serta instalasi terbukti, alur utama/error penting lulus pada
HP, telemetry diterima dengan metadata yang cocok, pemeriksaan privasi selesai,
dan issue penghambat ditangani. Pemilik project harus menyepakati periode serta
sampel pengamatan dan mencatat reviewer/persetujuannya. Korelasi dashboard atau
hasil AI saja tidak menentukan akar masalah.

Jika issue kritis muncul sesudah distribusi, hentikan perluasan/promosi dan
ikuti [prosedur penghentian/pemulihan sesuai track](../../README.md#penghentian-dan-pemulihan-distribusi).
Catat alasan, bukti, cakupan dampak, pemilik tindakan, waktu, serta target versi
perbaikan. Pemulihan bukan asumsi downgrade otomatis; rilis pengganti memerlukan
build number lebih tinggi dan pengujian kompatibilitas data/instalasi.

## 7. Penggunaan AI, log tersamarkan, dan validasi saran

AI/Codex digunakan untuk meninjau source, membantu menyusun probe dan pengujian,
menelaah keluaran perintah build/test, serta menyusun dokumentasi/refleksi.
Tidak ada log perangkat pengguna atau data dashboard nyata yang dianalisis
pada evaluasi ini. AI tidak dipakai untuk menciptakan bukti distribusi.

Dalam laporan ini konteks error build diringkas menjadi nama task, pesan I/O,
versi, dan commit. Path cache/host yang memuat identitas tidak disalin ke
laporan. Output demonstrasi baru mengganti path project menjadi `<PROJECT>`.
Data test adalah data sintetis. Penyaringan ini bukan jaminan bahwa arsip log
mentah lama sudah aman untuk dibagikan.

Sebelum menggunakan log lain dengan AI, buat salinan minimal dan hapus token,
header Authorization/cookie, password, private API key, email, ID pengguna,
serial/ID perangkat atau instalasi, URL privat/query, payload request/response,
isi formulir/chat/catatan, serta identitas pada path dan screenshot. Periksa juga
message exception, breadcrumbs, dan custom keys. Salinan yang belum lolos review
manusia tidak dikirim. Raw log, tester email, keystore, dan link unduhan privat
tetap berada di penyimpanan berakses terbatas di luar Git.

| Saran/hipotesis AI | Bukti dan cara memeriksa | Status kesimpulan |
| --- | --- | --- |
| Kehabisan ruang menghambat build | Cocokkan pesan I/O, ruang drive, lokasi cache Gradle, kemudian ulangi build setelah lingkungan diperbaiki | Keterbatasan ruang teramati; build sukses belum terbukti |
| Callback SDK selesai tidak sama dengan penerimaan server | Tinjau probe/await, fake test dan hasilnya, lalu cocokkan laporan di HP/dashboard | Perilaku lokal diuji; ingestion masih tertunda |
| Payload kategori tetap mengurangi data kustom sensitif | Tinjau enum/payload, test sukses/Batal/error; periksa laporan aktual termasuk metadata otomatis | Payload lokal diuji; review dashboard belum dilakukan |

Minta AI memberikan beberapa hipotesis beserta bukti pendukung/pembantah dan
langkah reproduksi. Validasi saran melalui kode pada commit yang sama, test
regresi, reproduksi perangkat dengan data sintetis, dan stack dashboard.
[Contoh prompt tersamarkan](../../README.md#ai-dan-log-yang-boleh-dibagikan)
tidak berisi log atau hasil pengamatan pengguna nyata. Saran AI tidak mengubah
HOLD menjadi GO tanpa bukti tersebut.

## 8. Langkah berikutnya

1. Pemilik project menyediakan ruang untuk cache Gradle/TEMP dan menghubungkan
   HP Android uji. Validasi application ID, endpoint/login internal, serta
   signing untuk jalur distribusi yang dipilih, mengacu pada
   [panduan release/signing Flutter](https://docs.flutter.dev/deployment/android#sign-the-app).
2. Bekukan source kandidat pada commit bersih, lalu jalankan
   `dart run tool/prepare_candidate.dart` dari project Flutter. Tool menjalankan
   dependency, format, analisis, test, dan AAB berurutan, menyimpan log, commit,
   SHA-256, dan receipt di folder privat `releases/`. Jangan memakai source
   berubah di tengah build atau mengklaim CI sukses dari commit lain.
3. Pemilik Console memastikan akses dan kelompok tester yang berwenang.
   Unggah melalui Internal testing atau Firebase App Distribution yang telah
   dikonfigurasi; catat release ID, waktu, versi/build, hash artefak, dan
   penyimpanan bukti privat. Berikan tautan hanya kepada tester yang ditentukan.
4. Tester memasang build tersebut dan menjalankan login yang dikonfigurasi,
   buat/buka catatan, validasi input, kegagalan akses data, dan feedback beta.
   Catat perangkat/OS, langkah, expected/actual, serta bukti tersamarkan.
5. Picu event dan satu non-fatal sintetis pada HP uji, cocokkan metadata dan
   stack di dashboard, dan lakukan review privasi. Jalankan fatal hanya bila
   diperlukan pada perangkat uji sesuai panduan resmi.
6. Isi [template bukti](telemetry-evidence.template.md), bandingkan stabilitas
   cohort/periode yang disepakati, reproduksi temuan, dan perbarui keputusan
   berikut reviewer, alasan, versi perbaikan, dan bukti. Sampai selesai, HOLD
   tetap berlaku.

Refleksi praktikum dijawab pada [README Week 14](../../README.md#refleksi-praktikum-rilis-beta),
bukan dianggap selesai hanya dengan tersedianya laporan ini.
