# Catatan Kasbon & Petty Cash Kantor

Aplikasi Flutter (Android & Web) untuk mencatat uang petty cash kantor, kasbon anggota tim, dan talangan uang pribadi agar tidak tercampur.

## Fitur Tahap 1 (Sudah Dibuat)
- **3 Pemantau Utama di Beranda**:
  1. **Kas Kantor di Tanganmu**: Uang kantor yang seharusnya ada di dompet/amplop saat ini.
  2. **Uang di Tim (Kasbon Aktif)**: Uang kantor yang sedang dibawa anggota tim.
  3. **Talangan Pribadi**: Uang pribadi yang terpakai untuk keperluan kantor dan perlu diganti.
- **Catat Kilat (Draft)**: Simpan nominal + sumber dana + foto nota dengan cepat agar tidak lupa.
- **Kasbon Tim & Penyelesaian (LPJ)**: Catat pemberian kasbon, input total belanja nota, hitung sisa uang, dan tandai pengembalian.
- **Ganti Talangan Pribadi**: Rekap dan lunasi talangan pribadi (dari kas kantor atau langsung dari finance).
- **Build APK Otomatis (GitHub Actions)**: Workflow `.github/workflows/build-apk.yml`.

## Cara Preview di Browser (jika Flutter SDK terpasang)
```bash
flutter create . --platforms=web,android --project-name catatan_kasbon
flutter pub get
flutter run -d chrome
```

## Cara Build APK via GitHub Actions (Tanpa Install Android SDK)
1. Push folder ini ke repository GitHub (`main` atau `master`).
2. Buka tab **Actions** di GitHub → pilih workflow **Build Android APK**.
3. Setelah selesai, download artifact **`catatan-kasbon-apk`** (`app-release.apk`) dan install di HP Android.
