# Catatan rilis · Campus Notify 1.0.1+3

Status: **kandidat internal HOLD, jangan perluas distribusi sebelum bukti pemeriksaan terpenuhi**. Versi aplikasi `1.0.1`, build number `3`; build number dinaikkan dari `2` pada Week 13. Source dasar adalah commit Week 13 `d667949a008bdcd05587091b1e7c8bd890a108ed`. Commit kandidat yang benar-benar diperiksa dicatat pada `candidate.json` dan bukti pemeriksaan di README.

## Perubahan

- Menyiapkan project Week 14 terpisah tanpa probe test yang sengaja gagal, cache, build, atau material signing dari Week 13.
- Memperbarui Android Gradle Plugin dari `9.1.0` ke `9.1.1` untuk memenuhi minimum Flutter CI `3.50.1`. Validasi dependency tetap aktif.
- Menambahkan dukungan file signing eksternal melalui `ANDROID_KEY_PROPERTIES`. Konfigurasi eksternal yang hilang/tidak lengkap menghentikan build tanpa fallback debug.
- Menambahkan pemeriksaan source yang telah di-commit, lima pemeriksaan/build berurutan, salinan AAB privat, hash SHA-256, log, dan receipt commit.
- Menambahkan CI Week 14 dengan SDK dipin dan tanpa upload binary publik. Environment default ditandai `internal-rc`; konfigurasi klien tetap dianggap publik.
- Menyamakan konfigurasi Firebase Android/Web melalui FlutterFire, menambahkan plugin Gradle Crashlytics, dan memasang handler error framework/async setelah inisialisasi Firebase.
- Menambahkan feedback beta dengan kategori tetap dan event `beta_feedback_sent`, tanpa parameter berisi formulir atau pengenal pribadi. Menambahkan pengujian fake dan smoke test monitoring untuk HP Android.
- Menambahkan entry uji telemetry Android terpisah dengan opt-in debug/profile, probe event/non-fatal bersama, dan konfirmasi untuk crash native uji. Melengkapi template bukti, triage, prosedur pemulihan distribusi, serta aturan penyamaran log sebelum analisis AI.

## Batasan kandidat

- Keputusan evaluasi telemetry: **HOLD, jangan perluas distribusi**. Bukti penerimaan perangkat/dashboard, metrik stabilitas pembanding, laporan tester, dan build kandidat yang berhasil belum tersedia. Tidak ada aksi penghentian/rollback track yang diklaim sudah dilakukan; penanggung jawab tindak lanjut adalah pemilik project/pelaksana praktikum.

- Default signing adalah debug signing internal. Keystore upload produksi, identitas aplikasi final, serta persetujuan rilis belum disiapkan. Jika memakai signing eksternal, hasilnya tetap memerlukan verifikasi sertifikat dan persetujuan manual.
- Application ID masih `com.example.campus_notify`, URL API masih contoh, dan autentikasi/server produksi belum divalidasi.
- Pengujian perangkat untuk Firebase, notifikasi, mikrofon, penyimpanan native, dan alur login belum dijalankan. Tidak menggunakan emulator pada pekerjaan ini.
- Gradle `9.3.1` masih memenuhi minimum AGP `9.1.1`, tetapi Flutter `3.50.1` telah memberi peringatan agar menyiapkan peningkatan ke Gradle `9.5.0`. Perubahan toolchain berikutnya memerlukan pemeriksaan dan build ulang.
- Kompatibilitas plugin Firebase/Kotlin perlu ditinjau sebelum upgrade SDK berikutnya; hasil test logika/widget bukan bukti seluruh integrasi perangkat telah benar.
- Tool kandidat menyimpan AAB dan receipt lengkap secara lokal pada folder `releases/`, bukan Git, GitHub Releases, atau artefak Actions publik. Keberhasilan penyimpanan kandidat belum diklaim sebelum tool dijalankan pada source yang telah di-commit. Kandidat ini tidak dikirim ke Play Store.
- Pengiriman error uji dan pencocokan versi `1.0.1 (3)` di dashboard Crashlytics serta event di Analytics masih menunggu HP Android. Konfigurasi berhasil bukan bukti laporan sudah diterima.
- Build AAB lokal dari commit implementasi `2f415cf4348a75db14e6c580fd1fdd23dc5fde29` mencapai optimasi R8, kemudian gagal karena drive C: penuh saat Gradle menyimpan cache/output native. AAB sukses dan receipt kandidat belum tersedia; lihat hasil pemeriksaan di README. Format, analisis, dan 54 unit/widget test lulus.

Versi berikutnya mengikuti perubahan nyata: perbaikan kompatibel berikutnya dapat memakai `1.0.2+4`; fitur kompatibel memakai kenaikan minor. Naikkan build number pada setiap unggahan distribusi baru dan jangan memindahkan tag rilis yang telah dipublikasikan.
