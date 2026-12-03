# Industry Challenge - Campus Notify

## Skenario dan batas review

Campus Notify membantu mahasiswa membaca pengumuman kampus dan menyimpan
catatan praktikum pribadi pada perangkat bersama atau pribadi. Pengguna dapat
berganti akun; catatan tidak boleh otomatis menjadi milik akun berikutnya.
Error aplikasi bisa dilaporkan ke pengelola, sehingga payload diagnostik juga
menjadi batas kepercayaan. Fitur AI/BYOK dan signing tetap mengikuti risk
register umum; tiga aset di bawah adalah fokus skenario ini.

Ini usulan review dan verifikasi untuk **satu sprint sepuluh hari kerja**,
bukan laporan pekerjaan tim/layanan yang sudah dilakukan. Kondisi aktual
mengacu pada source commit `070344b`, [security review](security-review.md),
[risk register](risk-register.md), dan [testing](security-testing.md).
Tidak ada data mahasiswa nyata, credential produksi atau ID pribadi dalam
skenario dan fixture.

## Tiga aset paling kritis

Rubrik K x D mengikuti [threat model](threat-model.md). Skor awal di sini
memakai baseline review awal; kontrol lanjutan dan risiko sisa dipisahkan agar
hasilnya tidak tampak seolah risiko sudah hilang.

| Aset kritis | Ancaman dan dampak | Risiko awal | Kontrol/status aktual |
| --- | --- | --- | --- |
| A01: identitas dan sesi access/refresh | Login atau sesi tidak sah membuka fitur; token dicuri/dicabut tetap dipakai. Dampak: akses dan tindakan tanpa identitas yang sah. | K3 x D3 = 9 Kritis, SEC-001 | Mock login sudah diganti kontrak HTTPS, rotasi dan fail-closed; secure storage serta error cleanup diuji lokal. Backend/revokasi nyata dan kegagalan storage native belum dibuktikan. |
| A02: isi dan integritas catatan pribadi | Akun berikutnya membaca/mengubah catatan sebelumnya; objek milik akun lain diakses berdasarkan ID; salinan storage/backup membuka data. | K2 x D3 = 6 Tinggi, SEC-006/005 | Query/insert dan validasi judul ada; backup/extraction dinonaktifkan pada konfigurasi. Schema/namespace pemilik dan enkripsi database belum tersedia; tidak diterima untuk data nyata. |
| A05: laporan error dan metadata diagnostik | Source JSON, argumen SQL, path atau isi catatan ikut ke UI/log/laporan dan tersebar ke pihak lain. | K2 x D3 = 6 Tinggi, SEC-004/009 | Handler/pesan disaring; test canary membuktikan jalur yang ditinjau. Metadata otomatis, native crash dan dashboard/retensi masih perlu review. |

## Dua kontrol yang wajib diterapkan

| Kontrol wajib | Kriteria yang harus dibuktikan | Status dan penanggung jawab |
| --- | --- | --- |
| C1: otorisasi identitas dan pemilik data pada setiap batas akses | Backend memverifikasi sesi dan pemilik dari identitas terautentikasi; mengganti ID/filter tidak membuka objek akun lain. Storage/cache lokal dipisahkan menurut pemilik yang sah. Token dicabut/401 menutup akses; 403 menolak objek tanpa refresh yang tidak perlu. Data lama tanpa pemilik tidak otomatis diserahkan ke akun pertama. | **Belum lengkap.** Pengembang backend bertanggung jawab pada otorisasi/revokasi; pengembang mobile pada namespace, cache dan migrasi. Kontrak client sudah diuji, backend/isolasi belum. |
| C2: minimisasi diagnostik sebelum data disajikan atau dikirim | Pesan error tetap dan frame yang diizinkan; tidak meneruskan exception, source JSON, argumen SQL, credential atau isi catatan mentah ke UI/logger/SDK. Event memakai nama/parameter yang ditentukan; dashboard/metadata ditinjau sebelum data nyata. | **Sebagian diterapkan.** Pengembang mobile mempertahankan test canary dan memeriksa catch lain; pemilik monitoring memeriksa akses, metadata dan retensi layanan. |

Secure storage, pengelolaan signing/secret eksternal dan HTTPS tetap merupakan
prasyarat project yang sudah direview, bukan alasan mengurangi C1/C2. Kontrol
di atas selaras dengan area AUTH/STORAGE dan PRIVACY pada
[OWASP MASVS](https://mas.owasp.org/MASVS/); belum merupakan sertifikasi MASVS.

## Dua risiko yang diterima secara sadar

Penerimaan berikut adalah keputusan teknis pengembang **hanya untuk demo lokal
dengan fixture sintetis**. Tidak mengatasnamakan persetujuan dosen, pemilik
produk atau layanan. Berlaku sampai akhir sprint usulan, atau berakhir lebih
awal ketika memakai data nyata, perangkat tester lain, mengubah desain atau
memperluas distribusi. Pemilik harus meninjau ulang saat kondisi itu berubah.

| Risiko yang diterima | Alasan dan trade-off | Batas, pemilik, dan pemicu peninjauan |
| --- | --- | --- |
| R1: catatan demo tidak dapat dipulihkan melalui backup/transfer yang dinonaktifkan, SEC-005; risiko sisa K1 x D3 = 3 Sedang | Fixture dapat dibuat ulang. Menolak salinan data yang tidak perlu dipilih meskipun pemulihan setelah reinstall/pergantian perangkat berkurang. Ini penerimaan risiko kehilangan ketersediaan data demo, bukan penerimaan kebocoran catatan nyata. | Pengembang mobile menjaga data tetap sintetis. Pemilik produk harus menyetujui desain pemulihan sebelum data nyata; verifikasi OEM masih tertunda. |
| R2: detail diagnosis hilang akibat redaksi, SEC-004/009; risiko sisa sedang/rendah sesuai jalur pada register | Pesan tetap dan stack terbatas mengurangi kemungkinan payload sensitif tersalin. Investigasi bisa lebih lambat; commit, operasi, test dan reproduksi aman dipakai sebagai pengganti detail mentah. | Pengembang mobile/monitoring memelihara test dan konteks aman. Tinjau bila issue tidak dapat ditriage atau sebelum layanan/perangkat nyata; jangan menambahkan raw log sebagai jalan pintas. |

Risiko akses lintas akun, backend yang belum terverifikasi, credential yang
tertinggal ketika delete gagal, dan metadata layanan belum diterima untuk
produksi. Keterbatasan waktu tidak mengubahnya menjadi risiko yang diterima.
Penerimaan R1/R2 tidak mengubah status rilis keseluruhan menjadi GO.

## Rencana verifikasi satu sprint

Peran di bawah adalah kebutuhan penanggung jawab, bukan klaim anggota tim
sudah ditugaskan. Prasyarat Hari 1: backend staging yang diizinkan, dua akun
uji sintetis, perangkat uji sah, serta akses monitoring terbatas. Jika tidak
tersedia, tandai verifikasi terkait **blocked**, selesaikan bagian lokal,
dan jangan mengganti bukti native/server dengan hasil fake.

| Hari kerja | Kegiatan / pemilik | Hasil yang harus dapat diperiksa |
| --- | --- | --- |
| 1-2 | Pengembang mobile/backend menyepakati identitas pemilik, aturan akses, revokasi dan perlakuan catatan lama; pemilik produk meninjau batas data. | Matriks akses akun A/B dan daftar kasus gagal. Data tanpa pemilik diisolasi sampai ada migrasi yang sah; tidak dihapus/ditetapkan pemilik secara sembarang. Catat prasyarat yang tersedia atau blocked. |
| 3-4 | Mobile/QA menjalankan regresi lokal dan menambah kasus namespace/cache dua akun, restart, write/delete gagal serta refresh bersamaan logout. | Format/analyze/test lulus pada commit yang sama; test menyatakan hasil, bukan hanya pemanggilan. Test lokal saat ini 96 lulus, kasus baru harus benar-benar dijalankan untuk dihitung. |
| 5-6 | Backend/QA mencoba request akun B terhadap ID dan daftar objek akun A, token tidak sah/kedaluwarsa/dicabut, dan refresh ulang. | Server menolak akses objek tanpa payload akun A; 401/403 dan revokasi sesuai kontrak. Log uji disamarkan. Fake 403 tidak memenuhi kriteria ini. |
| 7-8 | Mobile/QA menguji build sendiri pada perangkat: secure storage, logout/restart, backup/transfer, TLS dan kegagalan sertifikat. Pemilik endpoint menentukan kebutuhan pinning dan rencana rotasi. | Versi/build, commit, OS/device dan hasil nyata dicatat. Jika pinning diwajibkan, pin terverifikasi/backup tersedia dan koneksi ditolak sebelum credential terkirim; jika belum tersedia, status blocked/HOLD. |
| 9 | Mobile/monitoring memicu canary non-sensitif dan event tetap; tinjau UI, log, payload, metadata dan akses/retensi dashboard. Tinjau APK, permission dan signing kandidat terbaru. | Bukti C2 tanpa data pribadi; hash/commit artefak cocok. Tidak memakai APK snapshot lama sebagai bukti refactor baru. Tidak mengunggah APK/secret secara publik. |
| 10 | QA/pemilik produk menilai bukti C1/C2, risiko sisa, R1/R2 dan hasil perangkat/layanan. | Laporan GO/HOLD bersyarat, pemilik tindak lanjut dan catatan risiko. Risiko tinggi terbuka atau prasyarat blocked menahan distribusi; tanpa persetujuan produk, hasilnya hanya demo sintetis. |

Catat temuan per ID dengan kondisi awal, langkah reproduksi, hasil harapan/
aktual, dampak, severity, file/commit, bukti aman dan status. Bukti diperiksa
terhadap [matriks testing](security-testing.md), bukan dijumlahkan untuk
mengejar persentase atau jumlah pengujian.

## Trade-off keamanan, kegunaan dan jadwal

Verifikasi sesi online saat cold start menutup akses yang belum tervalidasi,
tetapi mengurangi kegunaan catatan offline. Jangan mengaktifkan token mock
untuk memulihkan pengalaman offline; rancang kebijakan akses offline terpisah
dengan pemilik data setelah C1 jelas. Isolasi pemilik dan migrasi memerlukan
waktu, tetapi menundanya sambil membuka data nyata berisiko tinggi.

Menonaktifkan backup dan meredaksi error mengurangi permukaan penyebaran data,
tetapi membatasi pemulihan serta memperlambat diagnosis. Trade-off itu diterima
hanya pada R1/R2. Pinning dapat menambah beban rotasi dan memutus akses ketika
sertifikat berganti; keputusan harus mempertimbangkan ancaman, transport dan
kemampuan operasi, bukan menanam pin sembarang agar checklist terlihat lengkap.

Jika sprint berakhir sebelum verifikasi backend/perangkat, kurangi cakupan
menjadi demo lokal sintetis dan jadwalkan pekerjaan terbuka. Jangan menurunkan
severity atau membuat bukti layanan untuk memenuhi jadwal. Kondisi saat review
ini: **HOLD**, dengan C1 belum lengkap dan verifikasi native/layanan tertunda.
