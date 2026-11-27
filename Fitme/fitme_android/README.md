# FitMe.ai untuk Android

FitMe.ai menggunakan Flutter dan Android WebView untuk menampilkan frontend asli langsung dari Django. Rute, warna, tata letak responsif, teks, dan logika pengguna mengikuti isi folder `frontend` pada proyek asli. Pemilih galeri dan kamera menggunakan Android. APK lokal terhubung ke Django selama server berjalan di laptop. Gunakan Flutter stabil 3.50 atau lebih baru.

## 1. Pasang proyek

1. Ekstrak `FitMe-Android-Local.zip` lewat **File Explorer → klik kanan → Extract All**.
2. Salin folder `fitme_android` ke dalam folder Fitme asli yang berisi `backend`, `frontend`, dan `requirements.txt`.
3. Di VS Code, klik **File → Open Folder** dan pilih folder Fitme asli untuk menjalankan Django.
4. Buka folder `fitme_android` pada jendela VS Code kedua melalui **File → New Window → File → Open Folder**. Folder ini berisi `pubspec.yaml` dan `lib/main.dart`.
5. Jika Flutter belum terpasang, ikuti [instalasi Flutter lewat VS Code](https://docs.flutter.dev/install/with-vs-code) dan [instalasi Android SDK](https://docs.flutter.dev/platform-integration/android/setup). Pada terminal VS Code, jalankan `flutter doctor -v`, lalu pastikan bagian **Android toolchain** siap.

## 2. Jalankan Django di laptop

Gunakan terminal VS Code pada folder Fitme asli. Bila server web FitMe sudah berjalan di port 8000, langsung periksa halaman pada langkah 3 di bawah. Bila belum, jalankan perintah berikut. Gunakan konfigurasi lokal `.env` yang selama ini dipakai FitMe agar akun dan riwayat sebelumnya tersedia.

1. Jika belum pernah menyiapkan lingkungan Python untuk proyek:

   ```powershell
   py -3.12 -m venv .venv-mobile
   .\.venv-mobile\Scripts\python.exe -m pip install -r requirements.txt
   ```

2. Jalankan Django dengan Python dari lingkungan yang disiapkan tadi, atau gunakan Python yang biasa kamu pakai untuk menjalankan FitMe:

   ```powershell
   $env:DJANGO_DEBUG = "1"
   $env:DJANGO_ALLOWED_HOSTS = "localhost,127.0.0.1,10.0.2.2"
   .\.venv-mobile\Scripts\python.exe backend\manage.py runserver 127.0.0.1:8000
   ```

3. Buka **http://127.0.0.1:8000/** di Chrome laptop dan **http://127.0.0.1:8000/api/health/** untuk memeriksa status database dan AI. Biarkan terminal Django terbuka.

Jika PostgreSQL lokal belum dapat diakses, pakai database uji terpisah. Buka terminal baru di folder Fitme asli, lalu jalankan:

```powershell
$env:FITME_SKIP_DOTENV = "1"
$env:DJANGO_DEBUG = "1"
$env:DJANGO_ALLOWED_HOSTS = "localhost,127.0.0.1,10.0.2.2"
$env:DATABASE_URL = "sqlite:///db-mobile-dev.sqlite3"
$env:AI_PROVIDER = "mock"
.\.venv-mobile\Scripts\python.exe backend\manage.py migrate
.\.venv-mobile\Scripts\python.exe backend\manage.py runserver 127.0.0.1:8000
```

Mode simulasi menyediakan hasil uji untuk analisis foto. Untuk menguji fitur rekomendasi dari Digital Wardrobe, kembali ke konfigurasi Gemini yang sudah berfungsi pada Django, lalu tambah setidaknya satu atasan dan satu bawahan.

## 3. Jalankan di HP Android

1. Di HP, ketuk **Build number / Nomor bentukan** tujuh kali dari **Pengaturan → Tentang ponsel**. Setelah opsi pengembang aktif, buka dan nyalakan **USB debugging**.
2. Hubungkan HP ke laptop dengan kabel data. Buka kunci HP dan tekan **Izinkan** pada permintaan USB debugging.
3. Di jendela VS Code yang membuka `fitme_android`, pilih **Terminal → New Terminal** dan jalankan:

   ```powershell
   flutter devices
   adb reverse tcp:8000 tcp:8000
   flutter pub get
   flutter run
   ```

   Jika PowerShell tidak mengenali `adb`, salin lokasi **Android SDK Location** dari **Android Studio → SDK Manager**. Untuk lokasi default, jalankan:

   ```powershell
   & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" reverse tcp:8000 tcp:8000
   ```

   Jika ada beberapa perangkat, pilih satu menggunakan ID dari `flutter devices`. Jalankan `adb -s ID_HP reverse tcp:8000 tcp:8000` dan `flutter run -d ID_HP`.

4. Untuk memakai tombol VS Code setelah `adb reverse` berhasil, klik **Run and Debug** di sidebar, pilih **FitMe.ai: HP Android lewat USB**, lalu klik tombol hijau **Run**. Alternatifnya, tekan **F5**.
5. Coba daftar atau login, unggah foto dari galeri dan kamera, jalankan analisis, buka riwayat, tambah item ke Digital Wardrobe, uji rekomendasi ketika Gemini tersedia, ubah profil, lalu logout. Uji juga tombol **Kembali** Android.

Untuk emulator, buka **Android Studio → Device Manager → Create Virtual Device** bila belum ada perangkat, lalu klik **Run**. Jalankan `flutter run --dart-define=FITME_URL=http://10.0.2.2:8000` atau pilih konfigurasi **FitMe.ai: emulator Android** di VS Code. Bila Django sudah berjalan dengan `DJANGO_ALLOWED_HOSTS` lain, pastikan `10.0.2.2` termasuk di dalamnya.

## 4. Buat dan pasang APK lokal

Setelah fitur teruji di perangkat, jalankan dari `fitme_android`:

```powershell
flutter build apk --debug
adb install -r .\build\app\outputs\flutter-apk\app-debug.apk
```

Sesudah USB tersambung kembali, jalankan ulang `adb reverse tcp:8000 tcp:8000` bila pengalihan port hilang. Laptop tetap menjalankan Django. Untuk berpindah ke server nanti, gunakan alamat HTTPS Django sebagai nilai `FITME_URL` saat menjalankan atau membangun ulang aplikasi. Server tersebut perlu menyediakan frontend dan API FitMe dari origin yang sama.

## 5. GitHub

Jika proyek berada di repo GitHub yang sudah ada, jalankan dari akar repo:

```powershell
git add fitme_android
git diff --cached --name-only
git commit -m "Add FitMe.ai Android app"
git push
```

Jika membuat repo baru, buka **GitHub → + → New repository → Private → Create repository**. Gunakan repo kosong bila akan mendorong riwayat lokal, lalu ikuti perintah `git remote add origin` dan `git push` yang muncul di GitHub. Sebelum commit, periksa file yang akan dikirim dan pastikan `.env`, lingkungan Python, database latihan, foto pengguna, serta APK lokal berada di luar staging. Tambahkan `.venv-mobile/` dan `db-mobile-dev.sqlite3*` ke `.gitignore` akar repositori jika kamu membuat keduanya.
