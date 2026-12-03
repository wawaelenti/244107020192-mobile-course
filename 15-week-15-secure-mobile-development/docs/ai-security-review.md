# AI Challenge - Review keamanan dengan verifikasi

Tanggal: 4 Desember 2026. Aplikasi: Campus Notify Week 15.
Baseline kode yang direview: commit `1d9a53e` (sesudah hardening awal),
versi source `1.0.2+4`. Temuan baru: **SEC-009**. Commit lanjutan memuat
refactoring, test dan laporan ini; lihat `git log -1 -- 15-week-15-secure-mobile-development`.

Dokumen/JSON ini adalah snapshot AI Challenge yang dikirim pada commit `3af59f6`.
Refactoring berikutnya memisahkan kontrak TokenStore dari SecureTokenStore;
status dan bukti terbaru berada di [security-testing.md](security-testing.md).
Referensi implementasi secure storage terkini adalah
[SecureTokenStore](../campus_notify/lib/data/secure_token_store.dart).

## Penggunaan AI dan pemilihan konteks

Reviewer awal adalah asisten AI Codex dalam sesi pengerjaan ini. Catatan di
bawah merangkum hipotesis AI dan pemeriksaan terhadap kode/test; bukan hasil
review manusia independen, pentest, atau klaim panggilan model kedua.
AI membantu menentukan hipotesis, refactoring, test, dan dokumentasi. Keputusan
teknis dibatasi oleh hasil test dan source, bukan keyakinan jawaban AI.

Instruksi challenge secara eksplisit mengizinkan review dengan AI. Tidak
ditemukan dokumen kebijakan AI kelas tambahan dalam folder Week 15 atau
instruksi repository; persetujuan khusus dosen tidak diklaim. Jika kebijakan
kelas yang diberikan di luar repository berbeda, aturan itu perlu dicocokkan
oleh peserta sebelum penyerahan. Tidak mengirim repository ke layanan review
eksternal; konteks review berupa potongan terpilih di bawah, sedangkan
pemeriksaan lanjutan menggunakan file lokal yang diperlukan.

Prompt tidak memuat nilai token, API key, credential Firebase, alamat email,
nama akun, isi catatan nyata, path pengguna OS, ataupun URL privat. Nama field
`access_token` dan `refresh_token` adalah schema, bukan nilai credential.
Endpoint dan data runtime sengaja tidak disertakan. Canary di test adalah
marker sintetis, bukan representasi data pribadi yang disamarkan sebagian.

## Prompt review awal yang digunakan

```text
Peran: reviewer keamanan aplikasi mobile.
Konteks: Flutter, Dio, sesi access/refresh token yang pada tugas disebut JWT,
dan repository catatan lokal. Format JWT serta backend belum dibuktikan.
Versi dari lockfile: Dio 5.11.1, flutter_secure_storage 11.2.0,
sqflite 2.4.4+1 dan sqflite_common 2.5.13+1.
Tugas: petakan potongan kode berikut ke OWASP Mobile Top 10 (2024).
Untuk setiap hipotesis, berikan kategori, alasan, dampak, bukti yang perlu
diperiksa dan langkah verifikasi. Tandai ketidakpastian. Bedakan kelemahan
yang terlihat dari dugaan yang membutuhkan konteks lain. Jangan mengarang API
atau perilaku paket. Jangan menyimpulkan enkripsi/validasi server dari UI.
Potongan adalah kutipan parsial baseline; bukan file lengkap yang dapat dirun.
```

Potongan yang diberikan, dengan komentar penunjuk file dan bagian yang dilewati:

```dart
// data/token_store.dart: field/operasi terpilih, tanpa nilai runtime.
final FlutterSecureStorage _storage;
static const _accessKey = 'access_token';
static const _refreshKey = 'refresh_token';
Future<String?> readAccess() => _storage.read(key: _accessKey);
Future<String?> readRefresh() => _storage.read(key: _refreshKey);

// data/auth_repository.dart: respons POST Dio; kontrak, bukan contoh token.
final response = await _client.post<Object?>(path, data: body);
final data = response.data;
// ... status 200 dan bentuk Map diperiksa sebelumnya ...
final access = data['access_token'];
final refresh = data['refresh_token'];
// ... kedua field harus String nonkosong ...
return AuthSession(access: access, refresh: refresh);

// features/notes/data/repositories/json_note_repository.dart:
final encoded = read();
final rows = encoded == null ? <dynamic>[] : jsonDecode(encoded) as List;
// ... mapping dan sorting di dalam try ...
} catch (error) {
  return (
    notes: <Note>[],
    failure: LocalFailure('Gagal membaca catatan browser: $error'),
  );
}

// features/notes/data/repositories/note_repository_impl.dart:
final rows = await db.query('notes', orderBy: 'updated_at DESC');
// ... mapping di dalam try ...
} catch (e) {
  return (
    notes: const <Note>[],
    failure: LocalFailure('Gagal membaca catatan: $e'),
  );
}
// ... catch addNote pada baseline juga menginterpolasi exception ...

// features/notes/presentation/page/note_page.dart:
error: (e, _) => ErrorView(
  message: '$e',
  onRetry: () => ref.invalidate(notesProvider),
),
// add_note_page.dart:
_error = result.failure?.message ?? 'Gagal menyimpan catatan.';
```

## Hipotesis awal AI, sebelum dianggap temuan

Kategori mengacu pada [daftar resmi OWASP Mobile Top 10 2024](https://owasp.github.io/www-project-mobile-top-10/).
Nomor ini bukan OWASP Web Top 10 atau daftar Mobile versi 2016.

| Hipotesis / kategori | Alasan dan dampak yang mungkin | Bukti yang perlu diperiksa | Langkah verifikasi dan ketidakpastian awal |
| --- | --- | --- | --- |
| AI-01 / **M6: Inadequate Privacy Controls** | Interpolasi exception dan penampilannya dapat menyalin isi catatan, path atau argumen operasi ke pesan error. Bila catatan berisi data pribadi, screenshot/laporan pengguna dapat menyebarkannya. | Isi `FormatException.toString`, exception sqflite versi terkunci, alur failure hingga widget. | Gunakan JSON rusak dan canary sintetis, periksa pesan repository dan UI; buat error tulis terkontrol. **Belum membuktikan pengiriman ke jaringan/log/dashboard.** Prioritas awal tinggi untuk kerahasiaan. |
| AI-02 / **M3: Insecure Authentication/Authorization**, terkait **M9: Insecure Data Storage** | Query seluruh tabel tanpa filter pemilik dapat membuka catatan akun sebelumnya. | Schema, factory database, cache, penggunaan repository setelah logout/pergantian akun. | Telusuri schema dan namespace, lalu rencanakan uji dua akun/perangkat. **Potongan query saja belum membuktikan ketiadaan isolasi database di factory.** |
| AI-03 / **M9: Insecure Data Storage**, terkait **M1: Improper Credential Usage** | Jika token ternyata disimpan sebagai preferensi plaintext, ekstraksi perangkat dapat membuka sesi. | Implementasi konkret `_storage`, konfigurasi platform, paket yang benar-benar dipakai. | Periksa tipe storage dan lockfile sebelum menyarankan migrasi. **Hipotesis bersyarat; tidak ada bukti token plaintext pada potongan ini.** |
| AI-04 / **M4: Insufficient Input/Output Validation** | Input catatan mungkin memicu SQL injection bila dirangkai menjadi SQL mentah. | Semua query/insert serta asal `orderBy`, schema dan validasi judul. | Cari raw SQL yang memuat input pengguna, tinjau insert berbasis map. **Tidak ada interpolasi input pada query yang ditampilkan; bukan temuan terkonfirmasi.** |
| AI-05 / **M3: Insecure Authentication/Authorization** | Client hanya memeriksa bentuk token; token kedaluwarsa/palsu berbahaya bila backend ikut mempercayainya. | Kontrak backend, validasi signature/issuer/audience/expiry server, penanganan 401 dan refresh client. | Periksa guard dan test refresh; uji backend dengan token tidak sah bila layanan tersedia. **Format JWT dan verifikasi backend belum diketahui; tidak boleh menyatakan bypass atau mewajibkan secret JWT di aplikasi.** |

Kategori adalah pengelompokan risiko, bukan bukti eksploitasi. AI tidak menemukan
bukti cukup untuk menambah temuan M2, M7, M8 atau M10 dari kutipan ini.
M5 (komunikasi) memerlukan interceptor/endpoint policy di luar kutipan.

## Koreksi dan keputusan setelah memeriksa konteks

| Hipotesis | Hasil verifikasi | Keputusan |
| --- | --- | --- |
| AI-01 | **Terbukti lokal.** Test awal pada source baseline gagal karena `failure.message` berisi canary dari JSON rusak. `notesProvider` membungkus pesan failure sebagai Exception; `NotesPage` dan form menyajikan pesan mentah. Source paket sqflite_common juga dapat menyertakan SQL/args dalam `SqfliteDatabaseException.toString`. | Diterima sebagai **SEC-009**, M6, K2 x D3 = 6 Tinggi ketika data catatan sensitif. Jalur JSON terbukti dengan parser nyata; potensi error native diperiksa dari source dan adapter uji. Tidak mengklaim kebocoran remote, crashlytics, atau SQL exception nyata pada Android. |
| AI-02 | Schema dan factory native/Web saat ini tidak memiliki `owner_id` atau namespace akun. Konteks menguatkan risiko, sudah tercatat sebagai SEC-006. | Tetap terbuka dengan prioritas tinggi; tidak membuat temuan duplikat. Perbaikan pesan tidak memperbaiki isolasi/enkripsi. Uji dua akun native masih belum dilakukan. |
| AI-03 | TokenStore pada baseline memakai `FlutterSecureStorage`, bukan SharedPreferences langsung; implementasi ini kemudian dipisahkan ke [SecureTokenStore](../campus_notify/lib/data/secure_token_store.dart). Nilai bukan konstanta dalam source. | Klaim token plaintext **ditolak sebagai false positive** pada source ini. Keamanan Keystore/browser/root tetap belum dibuktikan; nama API bukan bukti semua platform kebal ekstraksi. Tidak mengganti paket tanpa alasan. |
| AI-04 | Query memakai tabel/order tetap; insert memakai `db.insert` dengan map. Tidak ditemukan penggabungan input pengguna menjadi SQL pada dua operasi tersebut. | SQL injection **tidak terkonfirmasi; ditolak untuk jalur yang ditinjau**. Judul kosong sudah ditolak use case. JSON rusak perlu kegagalan aman, bukan penghapusan data otomatis. |
| AI-05 | Login kini lewat HTTPS backend, bukan token mock. Startup melakukan refresh, API client menangani 401 dan satu retry. Backend default masih placeholder dan tidak tersedia untuk audit. | Klaim bypass JWT **tidak dapat disimpulkan**. Client menerima token opaque; jangan menanam signing secret atau menganggap decode JWT sebagai otorisasi. Verifikasi server tetap bagian SEC-001 yang terbuka. |

**False negative/kekurangan review awal:** AI-01 mula-mula berfokus pada isi
pesan. Men-stringify exception juga dapat menjalankan `toString()` yang gagal;
filter global Crashlytics tidak melindungi failure yang sudah ditangani dan
ditampilkan widget. Selain repository, batas UI harus menolak detail dari
implementasi repository lain di masa depan. Test baru memeriksa kedua hal ini.
Redaksi global sebelumnya tidak membuat seluruh aplikasi bebas pesan mentah.

## Refactoring yang dipilih: SEC-009

Sebelum: empat catch repository menyisipkan exception, dan dua batas UI
memakai pesan dari bawah. Sesudah: [NoteErrorMessages](../campus_notify/lib/features/notes/domain/note_error_messages.dart)
menyediakan pesan baca/tulis tetap. Repository mengembalikan `LocalFailure`
tanpa menginspeksi objek error; daftar/form memilih pesan tetap berdasarkan
operasi. Tidak menambahkan print, logger, atau forwarding exception ke SDK.
Ini merupakan redaksi diagnostik pada sumbernya, mencakup pesan UI yang dapat
disalin ke laporan/log; **bukan klaim bahwa aplikasi sebelumnya mencetak log**.

File perubahan:

- [Repository JSON](../campus_notify/lib/features/notes/data/repositories/json_note_repository.dart)
  dan [repository SQLite](../campus_notify/lib/features/notes/data/repositories/note_repository_impl.dart).
- [Daftar](../campus_notify/lib/features/notes/presentation/page/note_page.dart)
  dan [form](../campus_notify/lib/features/notes/presentation/page/add_note_page.dart).

Kegagalan tetap kegagalan: tidak mengembalikan daftar kosong sebagai sukses,
tidak menimpa JSON rusak, dan tidak menghapus data. Draft form tetap tersedia
setelah simpan gagal; retry dapat berhasil. Validasi judul kosong tetap memberi
pesan validasi khusus karena berhenti sebelum operasi storage.

Risiko baru: rincian root cause (misalnya quota, disk penuh atau schema) tidak
lagi tersedia dari UI. Tradeoff ini diterima hanya untuk demo sintetis; diagnosis
menggunakan kategori operasi, commit, test dan reproduksi lokal dengan data
aman. Jangan menambahkan raw exception ke log sebagai pengganti. Diagnostic
code yang lebih rinci memerlukan klasifikasi allowlist terpisah bila dibutuhkan.

## Bukti dan pemeriksaan

Reproduksi sebelum refactor (exit 1, satu test sengaja gagal):

```powershell
flutter test --no-pub test/note_error_privacy_test.dart --plain-name 'malformed JSON' --reporter expanded
```

Cuplikan keluaran aktual; marker sepenuhnya sintetis, path mesin dihilangkan:

```text
SEC-009: note error privacy malformed JSON does not disclose source or overwrite old data [E]
Expected: not contains 'SYNTHETIC_PRIVATE_MARKER'
Actual: 'Gagal membaca catatan browser: FormatException: Unexpected end of input ...'
        '{"title":"SYNTHETIC_PRIVATE_MARKER"'
00:00 +0 -1: Some tests failed.
```

[Test privasi baru](../campus_notify/test/note_error_privacy_test.dart) memeriksa
parser JSON nyata, error read/write, exception yang `toString`-nya melempar,
database open gagal, pesan widget dari repository lain, preservasi draft dan
pemulihan retry. Test SQLite lama tetap memeriksa hasil query/insert dan kegagalan;
asersi detail mentah diubah menjadi pesan aman. Test UI lama tetap memeriksa
draft/retry, tidak dihapus untuk menghindari kegagalan.

Hasil final dan hash file dicatat pada [ai-review-verification.json](ai-review-verification.json).

| Pemeriksaan aktual | Hasil |
| --- | --- |
| Reproduksi sebelum refactor | Exit 1, satu test gagal karena marker sintetis masuk ke pesan. |
| Regresi terarah: test privasi baru, repository SQLite, dan layar catatan | Exit 0; 20 test lulus. |
| Format | Exit 0; 67 file Dart, 0 perubahan. |
| Analyze dengan fatal infos | Exit 0; tidak ada issue. |
| Seluruh unit/widget test | Exit 0; **81 test lulus**, termasuk 9 test baru (5 unit, 4 widget). |

Perintah dijalankan berurutan dari `campus_notify`:

```powershell
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --no-pub
flutter test --no-pub --reporter expanded
```

Tidak menjalankan emulator, tidak mengirim data ke Firebase/AI provider,
dan tidak membangun atau mengunggah APK baru untuk perubahan ini. APK serta
tangkapan layar review awal tetap bukti **sebelum challenge**, bukan bukti binary
hasil refactor. Versi source tetap `1.0.2+4` karena belum ada unggahan baru;
kandidat unggahan berikutnya perlu versi/build baru, build, CI dan uji perangkat.

## AI Verification Checklist

- [x] Referensi nyata: baseline `1d9a53e`, file/fungsi di prompt ada; perubahan
  sesudahnya ditunjukkan oleh diff commit dan hash bukti.
- [x] False positive: storage token plaintext dan SQL injection tidak dinyatakan
  sebagai temuan terbukti; format/verifikasi JWT server tetap tidak diketahui.
- [x] False negative: UI alternatif dan efek samping `toString()` ditambahkan
  setelah menelusuri konteks, lalu diuji.
- [x] Versi: lockfile digunakan, tidak memakai saran konfigurasi secure-storage
  versi 9/10 untuk paket 11.2.0. Tidak ada API baru atau upgrade dependensi.
- [x] Risiko refactor: berkurangnya detail diagnosis dicatat; kegagalan, draft,
  tidak menimpa data dan retry diverifikasi.
- [x] Bukti: test sebelum/sesudah, regresi, source paket lokal, dan sumber resmi
  mendukung keputusan. Bukti perangkat/server/dashboard tetap belum tersedia.

## Sumber dan batas verifikasi paket

- [OWASP M6](https://owasp.github.io/www-project-mobile-top-10/2023-risks/m6-inadequate-privacy-controls.html):
  minimisasi pemrosesan data pribadi mendasari pemilihan kategori. Path halaman
  memuat `2023-risks`; nomor kategori dicocokkan dengan daftar final **2024**.
- [Dart FormatException.toString](https://api.dart.dev/dart-core/FormatException/toString.html):
  deskripsi dapat menyertakan bagian `source`; test menjalankan perilaku ini
  pada SDK terpasang, bukan hanya mengandalkan dokumentasi versi terbaru.
- [API DatabaseException](https://pub.dev/documentation/sqflite/latest/sqflite/DatabaseException-class.html)
  menjelaskan pembungkus exception native. Karena halaman latest dapat berbeda,
  perilaku SQL/args diperiksa langsung pada dependency terkunci:
  `sqflite_common-2.5.13+1/lib/src/exception.dart`, metode
  `SqfliteDatabaseException.toString`, melalui package_config lokal.
- Pemakaian Dio 5.11.1 dan FlutterSecureStorage 11.2.0 dicocokkan dengan
  source paket terpasang dan test existing. Tidak menyimpulkan algoritma
  enkripsi atau seluruh perilaku native dari nama metode `read`/`write`.

Keputusan akhir: refactor SEC-009 diterima setelah verifikasi lokal. Risiko
isolasi catatan, backend, metadata dan perangkat pada risk register tetap
terbuka; status rilis keseluruhan tetap **HOLD**.
