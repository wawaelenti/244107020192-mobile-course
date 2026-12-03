# Campus Notify - Week 15

Versi `1.0.2+4`, melanjutkan source Week 14 dengan hardening autentikasi,
network, penghapusan credential/cache, error reporting, dan konfigurasi Android.

- [Security review dan bukti sebelum/sesudah](../docs/security-review.md)
- [Risk register dan keputusan HOLD](../docs/risk-register.md)
- [Threat model baseline](../docs/threat-model.md)
- [Screenshot nyata dari Flutter widget test](../screenshots/README.md)

Login/refresh memerlukan backend HTTPS dengan kontrak `/auth/login` dan
`/auth/refresh` (HTTP 200, kedua field token nonkosong). Default URL `.test`
adalah placeholder. Token lokal/mock tidak membuka sesi. Konfigurasi publik
endpoint dapat diberikan melalui `API_BASE_URL`; jangan mengirim credential
melalui `--dart-define`.

Perintah pemeriksaan dan hasilnya dicatat pada [README Week 15](../README.md).
Semua bukti menggunakan data sintetis. Tidak ada klaim verifikasi backend,
Keystore perangkat, TLS di wire, atau dashboard hanya berdasarkan fake test.
