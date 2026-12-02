# Template privat bukti telemetry dan triage

Status template: belum diisi; bukan bukti dashboard. Salin ke penyimpanan privat
`releases/telemetry/`. Lampirkan hanya bukti yang telah disamarkan.

## Identitas pengamatan

- Waktu dan zona waktu: belum tersedia
- Versi/build, source commit, SHA-256 artefak terpasang: belum tersedia
- Asal build dan hasil CI pada commit tersebut: belum tersedia
- Track/environment dan batas waktu pengamatan: belum tersedia
- Perangkat/model dan versi OS (tanpa serial/ID/email): belum tersedia
- Penanggung jawab pelaksanaan/review: belum ditetapkan
- Kelompok pembanding/cohort dan baseline versi/build: belum tersedia

## Penerimaan telemetry

| Pemeriksaan | Expected | Actual | Bukti privat tersamarkan |
| --- | --- | --- | --- |
| Event probe | `monitoring_setup_check`, `source=internal_test` | Belum diverifikasi | Belum tersedia |
| Event produk dari Home | `beta_feedback_sent`, `screen_name=home`, `outcome` sesuai pilihan | Belum diverifikasi | Belum tersedia |
| Non-fatal | `WEEK14_FIREBASE_SETUP_CHECK`, stack `TelemetryProbe.send`, fatal=false | Belum diverifikasi | Belum tersedia |
| Versi/perangkat | Sama dengan instalasi dan versi/build yang dicatat | Belum diverifikasi | Belum tersedia |
| Fatal opsional pada perangkat uji | Laporan setelah startup ulang; keterbatasan stack native dicatat | Belum dijalankan | Belum tersedia |
| Privasi laporan | Tidak ada credential/data pribadi pada salinan yang dibagikan | Belum ditinjau | Belum tersedia |

Catat langkah, waktu pemicu dan penerimaan, hasil aktual serta filter dashboard.
Pisahkan traffic DebugView/crash buatan dari cohort pengguna nyata.

## Perbandingan stabilitas

| Metrik | Baseline + window/cohort | Kandidat + window/cohort | Kesimpulan terbatas |
| --- | --- | --- | --- |
| Crash-free users + jumlah pengguna | Belum tersedia | Belum tersedia | Belum dapat dibandingkan |
| Crash-free sessions + jumlah sesi | Belum tersedia | Belum tersedia | Belum dapat dibandingkan |
| Issue baru/regresi + jumlah kejadian | Belum tersedia | Belum tersedia | Belum dapat dibandingkan |
| Pengguna terdampak per issue | Belum tersedia | Belum tersedia | Belum dapat dibandingkan |
| Versi/model/OS terdampak | Belum tersedia | Belum tersedia | Belum dapat dibandingkan |
| Laporan tester dan hasil alur utama | Belum tersedia | Belum tersedia | Belum dapat dibandingkan |

Kriteria periode/sampel yang disepakati pemilik rilis: belum ditetapkan.
Ketiadaan data tidak berarti nol kejadian atau 100% stabil.

## Satu catatan per issue

- Referensi issue privat/kode lokal; kategori/prioritas/dampak: belum tersedia
- Versi/commit/track dan rentang waktu: belum tersedia
- Jumlah terdampak/kejadian, denominator, model/OS: belum tersedia
- Bukti yang disamarkan dan frame stack aman: belum tersedia
- Langkah reproduksi dengan data sintetis: belum tersedia
- Expected / actual: belum tersedia
- Hipotesis dan bukti pendukung/pembantah: belum tersedia
- Hasil reproduksi: belum terkonfirmasi
- Pemilik tindakan, target versi/build perbaikan, tenggat: belum ditetapkan
- Perubahan kode/test regresi dan hasil uji perangkat: belum tersedia

## Keputusan rilis dan tindak lanjut

- Keputusan: HOLD sampai bukti wajib tersedia dan ditinjau
- Alasan/bukti, dampak pada alur utama, risiko: isi sesuai pengamatan
- Pemilik keputusan dan pelaksana: belum ditetapkan pada salinan ini
- Aksi track aktual, waktu, cakupan, versi pengganti: belum dilakukan
- Pemeriksaan kompatibilitas data/instalasi perbaikan: belum dilakukan
- Persetujuan melanjutkan, waktu, dan bukti: belum diberikan

## Penggunaan AI

- Salinan minimal, penghapusan data sensitif, dan reviewer: belum dilakukan
- Prompt tersamarkan, hipotesis AI, bukti yang masih kurang: belum tersedia
- Validasi melalui kode/test/perangkat dan hasilnya: belum dilakukan
- Kesimpulan yang dapat dibuktikan, bukan dugaan AI: belum tersedia
