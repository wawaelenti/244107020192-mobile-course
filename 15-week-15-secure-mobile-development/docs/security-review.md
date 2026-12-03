# Security review dan hardening - Campus Notify

Review 3-4 Desember 2026. Baseline: Week 14 commit
`1c644106d51868dbd2953c1f9d9d63de344fd025`, versi `1.0.1+3`.
Implementasi lanjutan berada di [campus_notify](../campus_notify/README.md),
versi `1.0.2+4`. [Threat model](threat-model.md) tetap menjadi catatan risiko
awal; status setelah perbaikan ada di [risk register](risk-register.md).

Lanjutan [AI Challenge](ai-security-review.md) memverifikasi dan memperbaiki
**SEC-009: detail error penyimpanan catatan masuk ke UI**, kategori M6 pada
OWASP Mobile Top 10 2024, risiko awal K2 x D3 = 6 Tinggi. Prompt tersamarkan,
bukti test gagal sebelum perbaikan, refactoring, dan keputusan ada di dokumen
tersebut. Bagian verifikasi APK/72 test di bawah adalah snapshot hardening
awal commit `1d9a53e`; hasil regresi kode lanjutan dicatat terpisah pada
[ai-review-verification.json](ai-review-verification.json).

Tahap testing berikutnya memisahkan kontrak storage/sesi dan menambah
penanganan error storage serta uji 401/403, route, refresh/logout. Lihat
[security-testing.md](security-testing.md) untuk implementasi dan batas bukti
terbaru; JSON tiap tahap sengaja dipertahankan sebagai snapshot masing-masing.

## Matriks hardening dan verifikasi

Ringkasan ini menyatukan bukti prioritas tinggi dari beberapa tahap. Test/fake
membuktikan perilaku client; konfigurasi/inspeksi membuktikan isi file atau
artefak yang diperiksa. Kolom keterbatasan tidak dinyatakan sudah selesai.

| Perbaikan / prioritas | Kode atau konfigurasi saat ini | Test / bukti yang benar-benar tersedia | Keterbatasan dan status |
| --- | --- | --- | --- |
| SEC-001, awal Kritis: autentikasi/restore | [AuthRepository](../campus_notify/lib/data/auth_repository.dart), [AuthNotifier](../campus_notify/lib/providers/auth_provider.dart) | [security_hardening_test.dart](../campus_notify/test/security_hardening_test.dart), [auth_push_test.dart](../campus_notify/test/auth_push_test.dart), [alur sesi](../campus_notify/test/security_session_flow_test.dart); capture sebelum/sesudah pada screenshots. | Client diperbaiki. Verifikasi token dan otorisasi backend nyata tetap terbuka. |
| SEC-002, awal Tinggi: HTTPS/origin | [EndpointPolicy](../campus_notify/lib/config/endpoint_policy.dart), [API client](../campus_notify/lib/data/api_client.dart) | Test menolak origin/HTTP/user-info sebelum token dibaca, tanpa retry redirect; manifest APK menunjukkan cleartext false. | Kontrak/policy lokal diperiksa; TLS/pinning native belum dibuktikan. |
| SEC-004, awal Tinggi: redaksi diagnostik | [SafeErrorReporter](../campus_notify/lib/services/safe_error_reporter.dart), [AiService](../campus_notify/lib/ai/ai_service.dart) | [firebase_error_handlers_test.dart](../campus_notify/test/firebase_error_handlers_test.dart) dan [ai_service_test.dart](../campus_notify/test/ai_service_test.dart): canary/pesan provider tidak diteruskan, collector tidak dipanggil, delivery gagal tidak rekursif. | Jalur ditinjau diperbaiki; metadata otomatis/native crash/dashboard belum diaudit. |
| SEC-005, awal Tinggi: backup/extraction | [Manifest](../campus_notify/android/app/src/main/AndroidManifest.xml), [extraction rules](../campus_notify/android/app/src/main/res/xml/data_extraction_rules.xml) | [Manifest APK awal setelah hardening](apk-manifest-review.txt) memperlihatkan backup/full-backup false dan referensi XML; XML exclude direview. | Konfigurasi diperbaiki. Bukti ini dari APK tahap awal; restore/transfer OEM belum diuji. |
| SEC-009, awal Tinggi: error catatan | [NoteErrorMessages](../campus_notify/lib/features/notes/domain/note_error_messages.dart), repository dan dua batas UI | [note_error_privacy_test.dart](../campus_notify/test/note_error_privacy_test.dart), test JSON gagal sebelum refactor dan lulus sesudah; [review AI](ai-security-review.md). | Tidak meneruskan raw error pada jalur yang diuji; tidak mengatasi isolasi/enkripsi catatan. |
| SEC-010, awal Tinggi bersyarat: storage error/logout | [SecureTokenStore](../campus_notify/lib/data/secure_token_store.dart), interceptor dan state sesi | [token_store_test.dart](../campus_notify/test/token_store_test.dart), [session_negative_test.dart](../campus_notify/test/session_negative_test.dart), alur sesi; write kedua gagal, delete gagal, request ditolak, UI logout tertutup. | Penguatan/penanganan client diuji. Rollback/delete fisik dan revokasi server tetap perlu bukti. |
| Secure storage, SEC-003 Sedang dan pendukung SEC-010 | TokenStore dipisahkan dari SecureTokenStore; bukan migrasi dari SharedPreferences | Fake/adapter storage serta mock plugin memeriksa kedua token, penghapusan BYOK, quota tetap dan cache menolak key yang sudah dihapus. | Enkripsi/Keystore tidak dibuktikan oleh fake. Baseline sudah memakai FlutterSecureStorage. |
| Secrets/build, pendukung A07/ENV-01 | [Gradle eksternal signing](../campus_notify/android/app/build.gradle.kts), [gitignore](../campus_notify/.gitignore), [AppConfig](../campus_notify/lib/config/app_config.dart) | Review statis memisahkan config publik dari credential; [audit APK](apk-audit.json) tidak menemukan nama file private-key/env yang dilarang; signature APK awal valid dan debug-signed. | Kontrol signing/ignore diwarisi dari Week 14, tidak diklaim sebagai perubahan baru. Signing/Secrets produksi belum dijalankan; pencarian nama file bukan bukti seluruh AOT/resource bebas secret. |

SEC-006 (isolasi/enkripsi catatan) dan SEC-007 (BYOK/media/provider) masih risiko
tinggi terbuka, bukan perbaikan yang diklaim selesai. Detail keputusan menerima
risiko tetap di [risk register](risk-register.md). Rencana satu sprint dan
trade-off skenario industri ada pada [industry challenge](industry-challenge.md),
sedangkan landasan sumber resmi terkumpul pada [referensi](references.md).

## Ruang lingkup dan inventaris

| Aset/data | Penyimpanan atau endpoint | Permission / batas kepercayaan |
| --- | --- | --- |
| Identitas dan sesi | `access_token`, `refresh_token` melalui FlutterSecureStorage | Perangkat ke backend; login dan refresh harus divalidasi server |
| API key Gemini dan kuota lokal | `ai_api_key`, `ai_daily_usage` pada secure storage | Key milik pengguna/BYOK; tidak ditanam sebagai credential aplikasi |
| Catatan | SQLite `notes.db`; Web `localStorage` key `campus_notify.notes.v1` | Belum ada pemilik akun atau enkripsi database pada schema |
| Chat/gambar/audio | RAM, file sementara, lalu request Gemini bila disetujui | Dialog konfirmasi AI, mikrofon runtime; retensi provider belum diverifikasi |
| API aplikasi | Default `https://example-campus-api.test`; `POST /auth/login`, `POST /auth/refresh` | Default adalah placeholder; operator harus menyediakan backend HTTPS nyata |
| Gemini | HTTPS `generativelanguage.googleapis.com/v1beta/models/...:streamGenerateContent` / `:generateContent` | Endpoint dari source; ketersediaan model/kuota provider belum diuji langsung |
| Telemetry | SDK Firebase project `campus-notify-cc71e`, event tetap, error tersaring | Data kustom dibatasi; metadata otomatis/IAM/retensi dashboard belum diaudit |
| Rilis | File signing eksternal, APK internal di `build/` yang diabaikan Git | Default signing masih debug internal, bukan persetujuan publikasi |

Android manifest mendeklarasikan `INTERNET`, `RECORD_AUDIO`, dan
`POST_NOTIFICATIONS`. Mikrofon dicek melalui `hasPermission()` sebelum rekaman;
notifikasi memiliki kode request permission tetapi inisialisasi `PushService`
di aplikasi normal masih dikomentari. `MainActivity` exported sebagai launcher
adalah konfigurasi yang diharapkan, bukan temuan otomatis. Info.plist iOS
memiliki uraian kamera, mikrofon, dan galeri; iOS tidak dibangun/diuji pada review ini.

## Metode, pencarian indikasi, dan batas bukti

1. Inventaris dan review source Dart, manifest/XML, Gradle, pubspec serta lockfile.
2. Pencarian kata sensitif memakai regex setara `api[_-]?key|secret|password|token`
   pada `lib`, tanpa `build`/`.dart_tool`. Jalankan `python tool/security_scan.py`
   dari project; [hasil](sensitive-scan.json) hanya memuat lokasi, hash source,
   dan klasifikasi kontekstual, tidak mencetak calon nilai secret.
3. Jalankan baseline login sebelum mengubah source, lalu regresi sesudah
   perbaikan pada Flutter test engine. Storage/HTTP/Crashlytics memakai mock atau
   adapter terkontrol; ini bukan pembuktian TLS di jaringan nyata atau Keystore.
4. Rekam PNG dari frame Flutter yang benar-benar dirender. Gambar bukan hasil
   generasi AI, bukan screenshot HP, dan bukan dashboard Firebase.
5. Build APK release internal sendiri; inspeksi ZIP memakai Python
   `zipfile` sebagai padanan `unzip -l`, lalu periksa manifest terkompilasi bila
   artefak tersedia. Hasil akhir dicatat di bagian verifikasi.

Review indikator menemukan nama variabel/form, nama key storage, header runtime,
dan konfigurasi klien Firebase. Menurut [panduan FlutterFire](https://firebase.google.com/docs/flutter/setup),
identitas konfigurasi client bukan private service account; ini juga berbeda
dari key Gemini milik pengguna. Tidak menyalin nilainya ke laporan. `TokenStore`
sudah memakai secure storage; contoh temuan "token dalam SharedPreferences
plaintext" tidak dapat dinyatakan dari source ini. Hasil keyword bukan bukti
secret tertanam dan juga bukan jaminan source/binary bebas secret.

Dependensi ditinjau dari pemakaian dan lockfile: Dio, http, secure storage,
sqflite, Firebase, image picker, dan record. Versi dikunci sesuai baseline;
tidak dilakukan upgrade massal. Informasi paket lebih baru bukan bukti CVE.
Audit advisories/SCA menyeluruh belum dilakukan dan tidak diklaim bersih.

## Temuan dan perbaikan

### SEC-001 - Autentikasi simulasi dan pemulihan sesi tanpa verifikasi

| Field | Isi |
| --- | --- |
| Bukti sebelum | [AuthRepository baseline](../../14-week-14-deploy-monitoring/campus_notify/lib/data/auth_repository.dart) mengembalikan token mock setelah pemeriksaan bentuk email/password; [AuthNotifier baseline](../../14-week-14-deploy-monitoring/campus_notify/lib/providers/auth_provider.dart) menilai sesi dari `token != null`. Screenshot [sebelum](../screenshots/01-sec001-before.png) direkam saat source masih identik baseline. |
| Reproduksi | Pada baseline dengan storage uji kosong, masukkan pasangan sintetis yang memenuhi bentuk form. Home menampilkan `Login berhasil` tanpa request autentikasi server. Nilai input tidak ditampilkan dalam gambar/laporan. |
| Dampak | Client menyatakan pengguna terautentikasi tanpa bukti identitas. Token lokal lama juga dapat membuka route UI. Otorisasi API server tetap wajib dan tidak dapat digantikan guard UI. |
| Kemungkinan / severity awal | Tinggi, K3 x D3 = 9, **Kritis**. |
| Mitigasi nyata | [AuthRepository baru](../campus_notify/lib/data/auth_repository.dart) memakai endpoint HTTPS, menolak offline/401/response token tidak lengkap, dan tidak membuat token lokal. Refresh mengembalikan pasangan baru untuk rotasi. [AuthNotifier](../campus_notify/lib/providers/auth_provider.dart) memverifikasi sesi tersimpan melalui backend, membersihkan sesi gagal, bukan hanya memeriksa keberadaan token. |
| Bukti sesudah | [Screenshot sesudah](../screenshots/02-sec001-after.png) dari aplikasi yang sama dengan adapter backend uji 401: tetap di login, tidak menyimpan sesi, dan tidak menampilkan body server. |
| Verifikasi | Grup SEC-001 pada [security_hardening_test.dart](../campus_notify/test/security_hardening_test.dart), [auth_push_test.dart](../campus_notify/test/auth_push_test.dart), serta [security_evidence_test.dart](../campus_notify/test/security_evidence_test.dart): penolakan, respons valid, rotasi, offline, dan token legacy. |
| Status / sisa | **Diperbaiki pada client; integrasi server terbuka.** Backend nyata, expiry, revokasi, peran dan otorisasi belum dibuktikan. Startup sengaja fail-closed; akses catatan setelah cold start memerlukan verifikasi sesi online. Kebijakan autentikasi offline produksi masih perlu keputusan desain. |

Kontrak backend yang harus disediakan: login menerima JSON field email/password;
refresh menerima field refresh token; keduanya mengembalikan HTTP 200 dengan
`access_token` dan `refresh_token` nonkosong. Nilai hanya berasal dari server.
Field tersebut adalah nama schema, bukan credential contoh. Jangan mengaktifkan
kembali autentikasi mock untuk membuat aplikasi tampak berhasil login.

### SEC-002 - Token dapat diteruskan ke endpoint di luar origin API

| Field | Isi |
| --- | --- |
| Bukti sebelum | [API client baseline](../../14-week-14-deploy-monitoring/campus_notify/lib/data/api_client.dart) menambahkan Authorization pada setiap request tanpa memeriksa `options.uri`; base URL dapat berupa HTTP. |
| Reproduksi | Gunakan adapter HTTP terkontrol, lalu panggil absolute URL origin lain atau URL HTTP. Pada kode lama, interceptor tidak memiliki penolakan sebelum pembacaan token. Tidak mengirim credential nyata ke host luar. |
| Dampak | Kesalahan konfigurasi/path URL dapat membawa sesi ke tujuan tak sesuai atau transport plaintext. |
| Kemungkinan / severity awal | Sedang, K2 x D3 = 6, **Tinggi**. |
| Mitigasi nyata | [EndpointPolicy](../campus_notify/lib/config/endpoint_policy.dart) mengharuskan HTTPS, host/port origin yang sama, tanpa user-info URL; [interceptor baru](../campus_notify/lib/data/api_client.dart) memeriksa URI **sebelum** membaca token. Redirect otomatis dinonaktifkan, timeout dibatasi. Policy juga digunakan oleh AuthRepository. |
| Verifikasi | Grup SEC-002: origin lain, HTTP, dan URL ber-user-info ditolak dengan **0 pembacaan token dan 0 panggilan adapter**; origin sah mendapat header yang diharapkan; respons redirect tidak diikuti. Ini verifikasi pipeline client, bukan rekaman TLS di wire. |
| Status / sisa | **Diperbaiki dan diuji lokal.** Kepercayaan sertifikat/OS dan endpoint yang dipilih operator masih membutuhkan pengujian perangkat/jaringan nyata. |

### SEC-003 - Logout mereset seluruh storage dan cache AI melewati key yang dihapus

| Field | Isi |
| --- | --- |
| Bukti sebelum | [TokenStore baseline](../../14-week-14-deploy-monitoring/campus_notify/lib/data/token_store.dart) memanggil `deleteAll()`. Kuota Gemini memakai secure storage yang sama. [AiService baseline](../../14-week-14-deploy-monitoring/campus_notify/lib/ai/ai_service.dart) mengembalikan cache teks sebelum memeriksa apakah API key masih ada. |
| Reproduksi | Isi storage uji dengan sesi, key AI, hitungan kuota, dan setting nonsensitif; lakukan logout. Secara terpisah, isi cache AI dengan respons sintetis, hapus key, lalu ulangi pertanyaan yang sama. Baseline tidak memisahkan penghapusan quota dari credential dan cache lookup mendahului pengecekan key. |
| Dampak | Logout dapat mereset guard kuota lokal; respons cache dapat dikembalikan meskipun credential AI sudah dihapus. |
| Kemungkinan / severity awal | Sedang, K2 x D2 = 4, **Sedang**; sensitivitas isi cache dapat menaikkan dampaknya. |
| Mitigasi nyata | [SecureTokenStore](../campus_notify/lib/data/secure_token_store.dart), implementasi kontrak TokenStore saat ini, menghapus access, refresh, dan key AI secara spesifik, **tetap menghapus BYOK**, tetapi mempertahankan kuota/setting lain. [AiService](../campus_notify/lib/ai/ai_service.dart) memeriksa key sebelum cache dan membersihkan cache saat `close()`. |
| Verifikasi | SEC-003 storage test melalui mock platform secure-storage membuktikan tiga credential hilang sementara kuota/setting tetap; test AI membuktikan permintaan cache setelah key dihapus gagal dan tidak membuat request baru. |
| Status / sisa | **Diperbaiki dan diuji lokal.** Kuota client masih bukan rate limit server. Ini tidak membuktikan penghapusan forensik RAM/flash atau keamanan perangkat root. |

### SEC-004 - Error mentah dapat membawa data sensitif ke telemetry/UI

| Field | Isi |
| --- | --- |
| Bukti sebelum | [Handler baseline](../../14-week-14-deploy-monitoring/campus_notify/lib/main.dart) meneruskan objek exception asli. AiService baseline mengambil `error.message` dari body provider dan menjadikannya pesan UI. |
| Reproduksi | Gunakan canary sintetis dalam exception/context/collector, frame file/URL luar, dan body HTTP error AI; amati argumen SDK palsu dan error yang diteruskan ke UI. Canary bukan credential/data pengguna dan tidak ditampilkan di screenshot. |
| Dampak | Pesan server, path, payload, atau identitas yang terdapat pada error dapat tersebar melalui log/UI/monitoring. |
| Kemungkinan / severity awal | Sedang, K2 x D3 = 6, **Tinggi**. |
| Mitigasi nyata | [SafeErrorReporter](../campus_notify/lib/services/safe_error_reporter.dart) mengirim kategori tetap dan frame package aplikasi yang diizinkan, tidak meneruskan message/context/collector asli, mematikan print detail, serta menahan kegagalan delivery agar tidak berulang melalui handler global. Pesan HTTP error AI diganti status generik; body provider tidak ditampilkan. Login membatasi pesan ke kategori aman. |
| Verifikasi | [firebase_error_handlers_test.dart](../campus_notify/test/firebase_error_handlers_test.dart) memeriksa canary/context tidak diteruskan, frame aman dipertahankan, URL/file luar dibuang, collector tidak dipanggil, fatal tetap benar, delivery gagal tidak rekursif. Test AI memastikan body error provider tidak masuk error UI. |
| Status / sisa | **Diperbaiki pada jalur yang ditinjau.** Metadata otomatis Firebase, native crash, serta catch/error UI lain belum diperiksa menyeluruh pada perangkat/dashboard. Frame eksternal/detail exception sengaja hilang; diagnosis perlu kode/line dan data uji yang aman. |

### SEC-005 - Kebijakan backup data lokal belum dinyatakan

| Field | Isi |
| --- | --- |
| Bukti sebelum | [Manifest baseline](../../14-week-14-deploy-monitoring/campus_notify/android/app/src/main/AndroidManifest.xml) tidak menyatakan opt-out backup/extraction. Aplikasi menyimpan catatan SQLite tanpa enkripsi eksplisit. |
| Reproduksi | Tinjau manifest baseline dan default backup platform; jangan menyatakan telah mengekstrak data perangkat jika restore/transfer belum diuji. |
| Dampak | Data yang tidak semestinya dipindahkan/di-backup dapat masuk salinan di luar konteks penggunaan perangkat semula. |
| Kemungkinan / severity awal | Sedang, K2 x D3 = 6, **Tinggi**. |
| Mitigasi nyata | [Manifest baru](../campus_notify/android/app/src/main/AndroidManifest.xml) menyatakan `allowBackup=false`, `fullBackupContent=false`, dan `dataExtractionRules`. [Aturan extraction](../campus_notify/android/app/src/main/res/xml/data_extraction_rules.xml) mengecualikan root/file/database/shared preferences/external dari cloud backup dan device transfer. Transport juga ditegaskan melalui `usesCleartextTraffic=false` dan [network config](../campus_notify/android/app/src/main/res/xml/network_security_config.xml) yang memakai system CA. |
| Verifikasi | XML diparse dan atribut/exclude direview; manifest APK final membuktikan flag backup/full-backup/cleartext false dan referensi aturan extraction/network tersedia. Pengujian backup/restore/transfer OEM nyata masih dibutuhkan. |
| Status / sisa | **Konfigurasi diperbaiki.** Backup dimatikan berarti pemulihan data pengguna tidak tersedia melalui jalur itu. Keputusan ini diterima hanya untuk demo sintetis; kebijakan pemulihan produksi membutuhkan persetujuan pemilik produk. |

Panduan konfigurasi mengikuti [Android Auto Backup](https://developer.android.com/identity/data/autobackup)
dan [Network Security Configuration](https://developer.android.com/privacy-and-security/security-config).
Perilaku backup/transfer dapat berbeda pada versi/OEM; source config saja bukan
bukti pengujian transfer. Penghapusan key menggunakan [API delete secure storage](https://pub.dev/documentation/flutter_secure_storage/latest/flutter_secure_storage/FlutterSecureStorage/delete.html),
bukan mengubah token menjadi SharedPreferences plaintext.

## Temuan tambahan dari inspeksi APK

### SEC-008 - Permission iklan ikut masuk melalui dependensi

| Field | Isi |
| --- | --- |
| Bukti sebelum | Inspeksi APK release pertama (bukan hanya source manifest) menemukan `AD_ID`, `ACCESS_ADSERVICES_AD_ID`, dan `ACCESS_ADSERVICES_ATTRIBUTION`. [Audit pertama](apk-before-ad-hardening.json) dan [manifest pertama](apk-manifest-before-ad-hardening.txt) dipertahankan sebagai bukti sebelum. |
| Reproduksi | Build APK sendiri, jalankan `aapt2 dump badging` lalu periksa `uses-permission`. Permission tersebut berasal dari hasil merge SDK; keberadaannya tidak membuktikan data sudah dikumpulkan. |
| Dampak | Kemampuan akses data iklan/atribusi yang tidak diperlukan untuk fitur catatan, AI, dan feedback beta. |
| Kemungkinan / severity awal | Sedang, K2 x D2 = 4, **Sedang**. |
| Mitigasi nyata | Manifest memakai `tools:node=remove` untuk tiga permission iklan, serta metadata `google_analytics_adid_collection_enabled=false` dan default ad-personalization false. Tidak mematikan event produk yang direncanakan. |
| Verifikasi | APK dibangun ulang setelah konfigurasi berubah; daftar permission dan metadata manifest terkompilasi harus diperiksa, bukan hanya keberadaan teks `remove` di source. Hasil final ada pada bagian verifikasi. |
| Status / sisa | **Diperbaiki dan diverifikasi pada APK final.** Tiga permission tidak lagi ada pada daftar `uses-permission`; kedua metadata bernilai false pada manifest terkompilasi. Metadata Analytics lain/consent/dashboard tetap terbuka. |

Pengaturan mengacu pada [panduan pengumpulan data Analytics Android](https://firebase.google.com/docs/analytics/android/configure-data-collection).
Permission yang dipasang library tidak otomatis diperlukan oleh fitur aplikasi.
Sebaliknya, atribut permission yang melindungi sebuah komponen (misalnya
`BIND_JOB_SERVICE` atau `DUMP`) bukan berarti aplikasi meminta permission itu;
inventaris izin memakai daftar `uses-permission` dari badging.

## Risiko tinggi yang belum diselesaikan

- **SEC-006:** catatan masih global per perangkat/browser, belum memiliki pemilik
  akun/enkripsi eksplisit. Migrasi tanpa identitas pemilik lama berisiko salah
  memindahkan/menghapus data; tidak dilakukan otomatis. Tetap terbuka dan
  menghalangi penggunaan dengan data nyata/multiakun.
- **SEC-007:** key Gemini tetap ada di client sesuai desain BYOK; instrumentation,
  pembatasan izin/biaya provider, file media, retensi AI, dan metadata telemetry
  memerlukan review lanjutan. Tidak dianggap selesai oleh secure storage atau
  dialog konfirmasi semata.
- Backend nyata, otorisasi server, signing produksi, audit advisories, serta
  verifikasi perangkat/dashboard belum tersedia sebagai bukti review ini.

## Verifikasi dan bukti visual

Hasil aktual tersimpan pada [verification.json](verification.json),
[audit ZIP](apk-audit.json), dan [manifest APK](apk-manifest-review.txt).

| Pemeriksaan | Hasil aktual |
| --- | --- |
| `flutter pub get` | Exit 0; lockfile tetap, tanpa dependensi baru. Peringatan 54 versi baru di luar constraint bukan temuan kerentanan. |
| `dart format --output=none --set-exit-if-changed .` | Exit 0; 65 file Dart, 0 perubahan. |
| `flutter analyze --fatal-infos --no-pub` | Exit 0, tidak ada issue. |
| `flutter test --no-pub --reporter expanded` | Exit 0; **72 test lulus**, termasuk regresi catatan, AI, autentikasi dan privasi telemetry. Baseline capture sebelumnya dijalankan terpisah: 1 test lulus. |
| `flutter build apk --release --target-platform android-arm64` | Dua build berhasil, sebelum dan sesudah SEC-008. Build final exit 0, 582,4 detik; APK 20.091.034 byte. Setelah test, perubahan source hanya konfigurasi manifest SEC-008; konfigurasi ini dibuktikan melalui build/inspeksi APK ulang. |
| Inspeksi ZIP setara `unzip -l` | 116 entri, manifest dan library Flutter ARM64 tersedia; tidak ada kecocokan nama file keystore, key.properties, .env, atau service-account. Ini bukan bukti tidak ada secret dalam AOT/resource. |
| `aapt2 dump badging` / `dump xmltree` | Package `com.example.campus_notify`, versi `1.0.2`, build 4, target SDK 36. Backup/full-backup/cleartext false, referensi extraction/network aktif, tiga permission iklan hilang, metadata iklan false. Izin gabungan lain dicatat di hasil manifest; komponen signature-protected bukan otomatis permission yang diminta. |
| `apksigner verify --print-certs` | Exit 0; sertifikat debug Android untuk pengujian internal. Subject/detail sertifikat tidak disalin ke laporan. **Belum signing produksi.** |
| Perangkat dan layanan | Tidak ada perangkat Android terhubung; tidak memakai emulator. Tidak mengklaim pemasangan APK, uji native storage/backup/TLS, atau penerimaan laporan dashboard Firebase. |

SHA-256 APK final:
`a9c6c021eaf8239bcc444e3a7b70790228db227f08e137c452826fcedcea0481`.
APK berada di `campus_notify/build/app/outputs/flutter-apk/app-release.apk`,
diabaikan Git dan tidak diunggah publik. Target Flutter adalah ARM64;
beberapa plugin turut menyertakan library JNI ABI lain. Ini tidak berarti
engine aplikasi tersedia untuk semua ABI pada daftar badging.

Binary dibuat dari working tree Week 15 yang kemudian di-commit bersama laporan,
bukan binary commit baseline Week 14. Fingerprint source yang dicatat terbatas
pada file dalam `source_files`; tidak mencakup seluruh toolchain/generated output
dan tidak menyatakan reproducible build. Commit pengiriman dapat diperiksa dengan
`git log -1 -- 15-week-15-secure-mobile-development`.

Kegagalan awal yang benar-benar terjadi juga dipertahankan: dua
info lint kurung blok diperbaiki; satu fixture alur catatan lama gagal karena
asumsi token lokal cukup untuk login. Fixture diperbarui dengan backend uji
eksplisit, tanpa menghapus pemeriksaan catatan atau melonggarkan policy produksi.

Lihat [keterangan screenshot](../screenshots/README.md). Kedua gambar login adalah
frame aplikasi nyata dari Flutter widget test dengan input sintetis yang tidak
ditampilkan. HTTP/secure-storage pada skenario itu terkontrol, bukan backend
produksi. Hash gambar baseline dan arsip script yang inputnya disamarkan berada
di folder screenshots. Gambar ketiga merupakan capture browser atas ringkasan
hasil lokal yang dihasilkan dari JSON bukti, bukan terminal/perangkat/dashboard.
Tidak memicu crash fatal atau menjalankan emulator.
