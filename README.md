# Rasa Lokal â€” Katalog UMKM

Aplikasi katalog mobile Flutter dengan login demo, pencarian, filter kategori, detail produk, CRUD, profil, dan penyimpanan lokal menggunakan `shared_preferences`.

## Membuka dan menjalankan di VS Code

1. Buka folder proyek ini di VS Code (`File > Open Folder`).
2. Pasang ekstensi **Flutter** dan **Dart**.
3. Pastikan Flutter SDK dan Android SDK terpasang. Jalankan `flutter doctor` dari terminal VS Code.
4. Hubungkan perangkat Android dengan USB debugging atau jalankan Android Emulator.
5. Jalankan `flutter pub get`, lalu tekan `F5` atau jalankan `flutter run`.

Login dan pendaftaran disimpan lokal di perangkat. Untuk masuk tanpa mendaftar, gunakan tombol **Isi akun demo** (`demo@rasalokal.id` / `123456`).

Semua produk bisa dibuka dengan mengetuk kartu. Tambah, ubah, dan hapus tersedia dari tombol tambah, menu tiga titik pada kartu, atau halaman detail. Pencarian mencakup nama, kategori, dan deskripsi.

## Build APK

```powershell
flutter pub get
flutter build apk --release
```

Hasilnya berada di `build/app/outputs/flutter-apk/app-release.apk`.

## Halaman

- Login
- Beranda katalog (pencarian dan filter)
- Detail produk
- Tambah/ubah produk
- Profil

Data awal contoh dimuat saat pertama kali aplikasi dibuka. Perubahan data tersimpan di perangkat.

## Repository pengumpulan

Repository pengumpulan: https://github.com/muhamadadira76-ops/uas-mobile-2405050. APK rilis tersedia sebagai `Rasa-Lokal.apk`, laporan screenshot lima halaman tersedia sebagai `laporan-uas.pdf`. Laporan UAS editable Word untuk M. Adira tersedia sebagai `Laporan_UAS_Rasa_Lokal_M_Adira_2405050.docx`.


