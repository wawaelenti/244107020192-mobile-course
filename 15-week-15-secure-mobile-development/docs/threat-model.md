# Threat model awal - Campus Notify

Tanggal: **3 Desember 2026**. Source acuan: aplikasi
[Campus Notify Week 14](../../14-week-14-deploy-monitoring/campus_notify/README.md),
versi `1.0.1+3`, commit `1c644106d51868dbd2953c1f9d9d63de344fd025`.

Tabel ini mempertahankan baseline sebelum hardening. Source Week 15 berada di
[campus_notify](../campus_notify/README.md), versi `1.0.2+4`; perubahan dan risiko
setelah perbaikan dicatat pada [security review](security-review.md) dan
[risk register](risk-register.md). Jangan membaca kontrol baseline sebagai
status implementasi terbaru.

## Ruang lingkup dan asumsi

Model mencakup sesi/login, catatan offline, fitur Gemini (teks, gambar, audio),
telemetry Firebase, dan konfigurasi signing/distribusi. Batas kepercayaannya
adalah pengguna ke aplikasi, aplikasi ke penyimpanan perangkat/browser,
aplikasi ke layanan eksternal, serta developer/CI ke artefak rilis.

Skenario mempertimbangkan pengguna lain pada perangkat yang sama, pelaku yang
mendapat akses perangkat/backup atau memodifikasi client, script berbahaya pada
origin browser, dan pihak yang memperoleh kredensial rilis. Backend autentikasi
produksi, IAM layanan, keamanan OS, serta isi laporan dashboard belum diaudit.
Kontrol yang disebut sudah ada berarti terlihat pada source; efektivitasnya
pada perangkat belum dibuktikan. Risiko adalah hipotesis untuk ditindaklanjuti,
bukan klaim bahwa eksploitasi sudah terjadi.

## Cara memberi tingkat risiko awal

Risiko awal adalah estimasi untuk versi yang ditinjau dengan kontrol saat ini,
sebelum perbaikan baru diterapkan. Skor menggunakan **kemungkinan (K) x dampak
(D)**, masing-masing 1-3:

- K1: membutuhkan kondisi/akses khusus; K2: masuk akal pada skenario yang
  disebutkan; K3: mudah dilakukan dengan perilaku client saat ini.
- D1: gangguan terbatas; D2: layanan terganggu atau kuota/biaya terdampak;
  D3: akses akun/data sensitif atau integritas rilis terdampak serius.
- Skor 1-2: **Rendah**; 3-4: **Sedang**; 6: **Tinggi**; 9: **Kritis**.

Ini rubrik lokal praktikum. Pemilahan aset, batas kepercayaan, ancaman, dan
mitigasi mengikuti pendekatan [OWASP Threat Modeling](https://cheatsheetseries.owasp.org/cheatsheets/Threat_Modeling_Cheat_Sheet.html).
Area pemeriksaan mengacu pada [OWASP MASVS](https://mas.owasp.org/MASVS/), terutama
AUTH, STORAGE, NETWORK, PRIVACY, dan CODE; skor di sini bukan skor sertifikasi MASVS.

## Tabel aset, ancaman, kontrol, dan risiko awal

| ID / aset aplikasi | Ancaman yang relevan | Kontrol yang sudah ada dan bukti source | Celah / batas kontrol saat ini | Risiko awal dan alasan |
| --- | --- | --- | --- | --- |
| A01 - Identitas pengguna, access token, refresh token, dan sesi | Pelaku melewati login atau memakai sesi yang tidak sah untuk mengakses fitur/data. | [TokenStore](../../14-week-14-deploy-monitoring/campus_notify/lib/data/token_store.dart) memakai `FlutterSecureStorage`. [API client](../../14-week-14-deploy-monitoring/campus_notify/lib/data/api_client.dart) menghapus sesi ketika refresh gagal atau retry kembali 401. [Router](../../14-week-14-deploy-monitoring/campus_notify/lib/main.dart) mengarahkan pengguna yang belum login ke halaman login. | [AuthRepository](../../14-week-14-deploy-monitoring/campus_notify/lib/data/auth_repository.dart) masih menerima email yang mengandung `@` dan password minimal enam karakter, lalu membuat token mock. [AuthNotifier](../../14-week-14-deploy-monitoring/campus_notify/lib/providers/auth_provider.dart) menilai sesi dari keberadaan token. Belum ada bukti verifikasi identitas, expiry/revokasi, atau otorisasi server; guard UI bukan pengganti otorisasi. | **Kritis - K3 x D3 = 9.** Identitas belum diverifikasi terhadap server, sehingga tidak layak digunakan sebagai autentikasi produksi. |
| A02 - Judul/isi catatan offline dan integritas penyimpanannya | Pengguna berikutnya pada perangkat yang sama melihat catatan akun sebelumnya; pembacaan atau perubahan data melalui ekstraksi penyimpanan/script browser. | [Database](../../14-week-14-deploy-monitoring/campus_notify/lib/features/notes/data/datasources/local/notes_database.dart) menggunakan direktori database aplikasi. [Repository](../../14-week-14-deploy-monitoring/campus_notify/lib/features/notes/data/repositories/note_repository_impl.dart) memakai API `db.query`/`db.insert`; [AddNote](../../14-week-14-deploy-monitoring/campus_notify/lib/features/notes/domain/usecases/add_note.dart) menolak judul kosong. | Skema `notes` tidak memiliki pemilik akun; query mengambil seluruh catatan. Enkripsi database dan aturan backup tidak dikonfigurasi secara eksplisit pada kode yang ditinjau. [Versi Web](../../14-week-14-deploy-monitoring/campus_notify/lib/features/notes/data/repositories/platform_note_repository_web.dart) memakai satu key `localStorage`, yang juga dapat dibaca script pada origin tersebut. Validasi judul tidak melindungi kerahasiaan/isolasi akun. | **Tinggi - K2 x D3 = 6.** Pergantian akun dan akses penyimpanan dapat membuka atau mengubah catatan pribadi. |
| A03 - API key Gemini dan kuota/biaya yang diizinkan key | Key diambil dari proses/perangkat yang dikompromikan, lalu dipakai di luar aplikasi untuk menghabiskan kuota atau menimbulkan biaya sesuai izin key. | [AiService](../../14-week-14-deploy-monitoring/campus_notify/lib/ai/ai_service.dart) membaca/menulis key melalui `FlutterSecureStorage`, memakai endpoint HTTPS dan header `x-goog-api-key`. [Dialog key](../../14-week-14-deploy-monitoring/campus_notify/lib/features/chat_screen.dart) memakai `obscureText`; nilai key tidak di-hardcode pada service. | Key tetap perlu tersedia di proses client agar request dapat dikirim. Secure storage dan input tersembunyi tidak menjamin perlindungan terhadap instrumentation pada perangkat yang dikompromikan. Pembatasan izin key, rotasi/revokasi, dan batas biaya pada layanan belum diverifikasi. | **Tinggi - K2 x D3 = 6.** Ekstraksi memerlukan akses/kondisi tertentu, tetapi key yang sah dapat disalahgunakan sesuai cakupan izinnya. |
| A04 - Isi chat, gambar/OCR, dan rekaman suara | Pengguna mengirim dokumen/percakapan sensitif ke penyedia AI; file sementara atau hasil percakapan terbaca pihak lain. | [ChatScreen](../../14-week-14-deploy-monitoring/campus_notify/lib/features/chat_screen.dart) meminta konfirmasi privasi sebelum pengiriman, memeriksa izin mikrofon, membatasi rekaman 60 detik, dan mencoba menghapus file rekaman pada blok `finally`. [AiService](../../14-week-14-deploy-monitoring/campus_notify/lib/ai/ai_service.dart) menolak file kosong/lebih dari 15 MB serta mengirim melalui HTTPS. | Konfirmasi tidak menyamarkan isi file/pesan. Data yang disetujui tetap dikirim ke layanan eksternal. Penghapusan file ketika proses mati mendadak, pengelolaan file gambar, retensi penyedia, dan kebijakan privasi belum diverifikasi. | **Tinggi - K2 x D3 = 6.** Kesalahan pemilihan atau isi kiriman dapat mengekspos data pribadi, meskipun pengguna menekan konfirmasi. |
| A05 - Laporan Crashlytics, event Analytics, dan konteks diagnostik | Pesan exception, breadcrumbs, atau metadata membawa token, email, ID, isi catatan/chat, atau URL privat ke layanan monitoring/log. | [Event feedback](../../14-week-14-deploy-monitoring/campus_notify/lib/services/beta_feedback_analytics.dart) hanya memakai `screen_name=home` dan kategori enum `outcome`. [Probe](../../14-week-14-deploy-monitoring/campus_notify/lib/services/telemetry_probe.dart) memakai marker sintetis, parameter tetap, dan `printDetails=false`. Tidak menambahkan `setUserId` pada implementasi ini. | [Handler global](../../14-week-14-deploy-monitoring/campus_notify/lib/main.dart) meneruskan error/stack yang diterima; tidak ada lapisan redaksi terpusat pada handler. Pembatasan payload event tidak melindungi seluruh exception atau metadata otomatis SDK. Pemeriksaan laporan dashboard/akses/retensi belum terbukti. | **Tinggi - K2 x D3 = 6.** Konteks error atau metadata dapat memperluas kebocoran data ke layanan eksternal. |
| A06 - Ketersediaan fitur AI dan batas pemakaian layanan | Request berulang, reset state client, atau perubahan waktu perangkat melewati kuota lokal sehingga layanan lambat, kuota habis, atau biaya meningkat. | [AiService](../../14-week-14-deploy-monitoring/campus_notify/lib/ai/ai_service.dart) membatasi 20 request baru per hari UTC, menyimpan hitungan di secure storage, menserialisasi pembaruan hitungan, memberi timeout request, dan memakai cache respons di memori. | Hitungan/waktu berada pada client dan bukan rate limit layanan. Reset penyimpanan atau client yang dimodifikasi dapat melewatinya; pembatasan server/provider belum diverifikasi. | **Sedang - K2 x D2 = 4.** Fitur AI/kuota terdampak, sementara fitur catatan offline tidak bergantung pada layanan AI. |
| A07 - Material signing, source, dan integritas APK/AAB rilis | Keystore/password atau akses rilis bocor; artefak yang diganti/ditandatangani tidak semestinya dipercaya sebagai aplikasi resmi. | [Gradle release](../../14-week-14-deploy-monitoring/campus_notify/android/app/build.gradle.kts) dapat membaca signing dari file eksternal `ANDROID_KEY_PROPERTIES` dan menolak konfigurasi eksternal tidak lengkap. [Gitignore](../../14-week-14-deploy-monitoring/campus_notify/.gitignore) mengecualikan file keystore/properti/secret; [workflow kandidat](../../.github/workflows/week14-release-candidate.yml) memakai `contents: read` dan tidak mengunggah binary. | Default signing masih debug bila file eksternal tidak disediakan. Keystore produksi, akses pemilik rilis, sertifikat, dan artefak final belum diverifikasi. `.gitignore` tidak mengendalikan akses ke file di luar Git atau melindungi key yang sudah bocor. Keystore produksi adalah aset yang harus dilindungi bila nanti disiapkan, bukan bukti sudah tersedia. | **Tinggi - K2 x D3 = 6.** Penyalahgunaan material atau akses rilis dapat merusak kepercayaan terhadap distribusi aplikasi. |

## Prioritas pemeriksaan berikutnya

1. **A01:** ganti autentikasi mock sebelum penggunaan nyata; buktikan pemeriksaan
   identitas dan otorisasi di server, expiry/revokasi, serta penanganan sesi gagal.
2. **A02:** tentukan pemilik data lokal, uji logout/pergantian akun, dan pilih
   perlindungan penyimpanan/backup sesuai sensitivitas catatan.
3. **A03-A05:** verifikasi pembatasan key, minimisasi data AI/monitoring,
   pembersihan file, dan redaksi exception sebelum menguji dengan data nyata.
4. **A06-A07:** buktikan pembatasan layanan serta signing dan keterlacakan artefak
   sebelum memperluas distribusi. Catat pengujian, hasil, dan risiko setelah
   perbaikan sebagai pembaruan model ini.

Kontrol/perbaikan pada daftar prioritas adalah pekerjaan lanjutan, bukan kontrol
yang sudah diterapkan. Konfigurasi klien Firebase pada `firebase_options.dart`
berisi identitas publik aplikasi; jangan menyamakannya dengan private API key
Gemini, token sesi, atau keystore. Keamanan akses layanan tetap perlu diperiksa
pada kontrol server/IAM yang relevan.

Model awal ini belum mencakup audit dependency, pengujian perangkat yang
di-root, backup/restore, lalu lintas jaringan, atau hak akses dashboard. Tidak
menyalin nilai key, token, data pengguna, atau log sensitif ke dokumen.
