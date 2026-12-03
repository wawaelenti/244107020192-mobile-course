# Risk register - Campus Notify Week 15

Review 3-4 Desember 2026. Rubrik K x D dan baseline berada pada
[threat-model.md](threat-model.md); bukti/reproduksi ada di
[security-review.md](security-review.md). Risiko sisa adalah estimasi berbasis
source dan hasil lokal, bukan hasil pentest perangkat atau persetujuan produksi.

| ID / aset terkait | Risiko awal | Perubahan dan status | Risiko sisa | Keputusan / pemilik / syarat penutupan |
| --- | --- | --- | --- | --- |
| SEC-001 / A01 | 9 Kritis | Diperbaiki pada client: login/refresh server, rotasi pasangan token, verifikasi sesi tersimpan, fail-closed. Integrasi backend masih terbuka. | K2 x D3 = 6 Tinggi | **Tidak diterima untuk produksi.** Pemilik backend/project wajib membuktikan otorisasi, expiry, revokasi, dan uji akun nyata terkontrol. Cold start offline kini menolak sesi belum terverifikasi; desain akses offline perlu ditinjau. |
| SEC-002 / A01, A03 | 6 Tinggi | Diperbaiki lokal: HTTPS + exact origin sebelum token dibaca, tanpa redirect otomatis, timeout terbatas. Kontrak error sertifikat diuji dengan fault injection; pinning belum diterapkan. | K1 x D3 = 3 Sedang untuk policy origin; native/pinning belum dinilai | Demo sintetis terbatas dapat berjalan. Pemilik project perlu menetapkan pin/rotasi bila diperlukan dan uji TLS, proxy tidak dipercaya, redirect serta endpoint pada perangkat. Fault injection bukan bukti pinning. |
| SEC-003 / A03, A06 | 4 Sedang | Diperbaiki lokal: logout menghapus credential termasuk BYOK tanpa mereset quota; cache teks memerlukan key aktif. | K1 x D2 = 2 Rendah untuk jalur ini | **Diterima terbatas pada praktikum lokal**, sebab state/pemanggilan sudah diuji dan tidak memakai credential nyata. Rate limit server dan ekstraksi RAM/root tetap di luar kontrol ini. Tinjau ulang sebelum penggunaan nyata. |
| SEC-004 / A05 | 6 Tinggi | Diperbaiki pada handler global, login dan HTTP error AI; kategori tetap, stack allowlist, detail raw dibuang, delivery gagal tidak rekursif. | K2 x D2 = 4 Sedang | Tradeoff hilangnya detail diagnosis **diterima untuk demo sintetis** demi minimisasi data. Pemilik monitoring harus memeriksa metadata otomatis, native crash, dan catch lain pada perangkat/dashboard sebelum menerima risiko produksi. |
| SEC-005 / A02 | 6 Tinggi | Manifest/aturan backup dan extraction diperbaiki; cleartext/system-CA policy dinyatakan eksplisit. | K1 x D3 = 3 Sedang | **Diterima hanya untuk demo tanpa data nyata.** Menonaktifkan backup mengurangi kemampuan pemulihan. Pemilik produk perlu menyetujui kebijakan backup dan menguji restore/transfer OEM. Tidak mengatasi SQLite plaintext pada perangkat root. |
| SEC-006 / A02 | 6 Tinggi | **Terbuka:** schema/namespace catatan belum memisahkan akun dan belum memakai enkripsi eksplisit. | K2 x D3 = 6 Tinggi | **Tidak diterima untuk produksi.** Pemilik data menentukan identitas pemilik, migrasi aman, enkripsi/backup, serta uji pergantian akun. Tidak menghapus data lama demi menyembunyikan temuan. |
| SEC-007 / A03, A04, A06 | 6 Tinggi / 4 Sedang | **Terbuka:** BYOK client, batas provider, media sementara saat proses mati, retensi pihak ketiga dan metadata otomatis belum dibuktikan aman. | K2 x D3 = 6 Tinggi untuk kerahasiaan; 4 Sedang untuk kuota | **Tidak diterima untuk data nyata.** Pemilik project meninjau pembatasan/revokasi key atau broker backend, pembersihan media, consent/retensi dan rate limit server. |
| SEC-008 / A05 | 4 Sedang | APK pertama membuktikan permission iklan yang tidak dipakai fitur; APK final membuktikan tiga permission hilang dan metadata pengumpulan/personalisasi iklan false. | K1 x D2 = 2 Rendah untuk permission tersebut | **Diterima terbatas untuk demo sintetis** karena kebijakan manifest sudah dibuktikan pada APK final. SDK metadata lain/consent tidak dinyatakan selesai dan tetap memerlukan review pemilik monitoring. |
| SEC-009 / A02, A05 | K2 x D3 = 6 Tinggi | AI Challenge: error JSON benar-benar membawa source ke failure/UI. Repository baca/tulis dan dua batas UI diperbaiki dengan pesan tetap; tidak ada stringify/forwarding raw error. Test memeriksa redaksi, kegagalan, data lama/draft dan retry. | K1 x D2 = 2 Rendah untuk jalur error catatan yang ditinjau | **Diterima hanya untuk demo sintetis** setelah test lokal; hilangnya detail diagnosis dipilih demi minimisasi data. Pemilik project meninjau kode error aman bila dibutuhkan. Tidak menutup SEC-006 atau membuktikan seluruh log/native exception bebas data pribadi. Bukti: [AI review](ai-security-review.md). |
| SEC-010 / A01, A03 | K2 x D3 = 6 Tinggi bersyarat ketika operasi storage gagal | Review statis menemukan jalur read/save/delete dapat menggagalkan penyelesaian interceptor atau logout sebelum UI ditutup. Kontrak/fake ditambahkan; error ditangani, write pasangan mencoba rollback, delete mencoba semua credential, dan UI ditutup walau delete gagal. Uji fault injection sesudah perbaikan ada di [security-testing.md](security-testing.md); bukan reproduksi native sebelum perbaikan. | K1 x D3 = 3 Sedang; credential fisik bisa tertinggal bila delete/rollback gagal | **Tidak diterima untuk data nyata** sebelum uji perangkat, pemulihan storage dan revokasi server. Menutup UI tidak menjamin credential terhapus atau token server dicabut. Pemilik mobile/backend perlu menguji restart setelah delete gagal dan race refresh/logout. |
| ENV-01 / A07 | Build/QA belum lengkap | Regresi terbaru 96 test, analyze dan format lulus. Entry integration sesi disiapkan dan dianalisis; belum dijalankan pada perangkat. APK/ZIP/manifest/signature yang diperiksa berasal dari snapshot hardening awal (72 test); belum dibangun ulang setelah SEC-009/010. APK masih debug-signed; CI commit lanjutan belum dijalankan. | Belum dapat disimpulkan untuk native/runtime | **Tidak diterima untuk promosi.** Pemilik rilis harus melengkapi build terbaru, signing produksi, perangkat, jaringan/storage/backup/pinning native, backend dan hasil CI. Build lokal bukan pengganti QA perangkat. |

## Batas penerimaan risiko

Penerimaan di tabel adalah keputusan teknis untuk pekerjaan **lokal dengan data
sintetis**, bukan persetujuan dosen/pemilik layanan dan bukan izin distribusi.
Tidak ada credential produksi, data pribadi, atau pengunggahan artefak publik
yang dibenarkan oleh keputusan ini. Penerimaan berakhir ketika beralih ke data
nyata, perangkat pengguna lain, perluasan distribusi, atau perubahan desain.

Pada [industry challenge](industry-challenge.md), dua keputusan demo ini
dipilih secara eksplisit: R1 kehilangan pemulihan backup (SEC-005), dan R2
berkurangnya detail diagnosis akibat redaksi (SEC-004/009). Rencana sprint
membatasi keduanya sampai akhir sprint usulan atau pemicu peninjauan lebih
awal; bukan persetujuan produksi dan bukan penerimaan risiko lintas akun.

Status keseluruhan: **HOLD untuk produksi/perluasan beta**. Enam kelompok
hardening awal serta refactoring SEC-009/010 telah dibuat, tetapi risiko tinggi tidak otomatis hilang karena
test lulus. Setiap penutupan berikutnya memerlukan pemilik, waktu, commit,
hasil regresi/perangkat dan bukti tersamarkan. Risiko tinggi yang masih terbuka
memerlukan penanganan, bukan sekadar mengganti label menjadi diterima.
