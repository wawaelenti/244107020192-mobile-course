# Campus Notify · Week 14

Kandidat rilis internal `1.0.1+3`, melanjutkan fitur Catatan offline dan 45 unit/widget test dari Week 13. [README Week 14](../README.md) menjelaskan pemeriksaan kandidat, signing, penyimpanan privat, serta hasil CI. [Catatan rilis](../RELEASE_NOTES.md) mencatat perubahan dan batasan.

Jalankan dari folder ini setelah source kandidat di-commit:

```powershell
dart run tool/prepare_candidate.dart
```

Tool menjalankan lima perintah praktikum secara berurutan dan menyimpan AAB, log, SHA-256, serta commit ke `../releases/` yang diabaikan Git. CI Week 14 tidak mengunggah AAB sebagai artefak publik. Tanpa konfigurasi signing eksternal, hasilnya memakai debug signing untuk evaluasi internal; belum siap diunggah ke Play Store.

Monitoring memakai Firebase Crashlytics dan Analytics, dengan konfigurasi Android/Web dari FlutterFire. Event `beta_feedback_sent` hanya membawa `screen_name=home` dan kategori tetap `outcome`. Arti event, perintah smoke test HP Android, hasil 54 test lokal, dan status verifikasi dashboard yang belum dilakukan tercatat pada [README Week 14](../README.md#firebase-dan-monitoring).
