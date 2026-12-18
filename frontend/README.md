# JaFun — Frontend Flutter

Aplikasi belajar aksara Jawa (JaFun) untuk siswa dan guru.

## Menjalankan

1. Pastikan backend JaFun sudah hidup di `http://localhost:3001`
   (`docker compose up -d --build` di folder `backend/`).
2. Ambil dependency:

   ```bash
   flutter pub get
   ```

3. Jalankan di Android emulator:

   ```bash
   flutter run -d emulator-5554
   ```

   Emulator mengakses backend lewat `http://10.0.2.2:3001`
   (lihat `lib/services/api_client.dart`).

4. Untuk perangkat/alamat lain, override base URL:

   ```bash
   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3001
   ```

## Masuk dengan Google (khusus siswa)

Tombol **Masuk dengan Google** hanya ada di halaman login dan pendaftaran
siswa. Login guru/admin tetap memakai email dan kata sandi.

Google Sign-In memakai Client ID **Web** sebagai `serverClientId` agar Google
mengembalikan ID token untuk diverifikasi backend. Client ID tidak ditulis di
kode; isi lewat `--dart-define`:

```bash
flutter run -d <device-id> \
  --dart-define=API_BASE_URL=http://localhost:3001 \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=<client-id-web>.apps.googleusercontent.com
```

Tanpa `GOOGLE_SERVER_CLIENT_ID`, tombol tetap tampil tetapi menampilkan pesan
"Masuk Google belum dikonfigurasi" (tidak crash). Jangan menaruh Client ID,
token, atau rahasia lain di kode/log.

Checklist Google Cloud sebelum menguji di perangkat:

1. Buat OAuth client ID tipe **Android** untuk package name
   `com.jafun.app` dan daftarkan **SHA-1 keystore** yang dipakai build
   (debug: `cd android && ./gradlew signingReport`, atau
   `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`;
   rilis: keystore rilis yang dipakai). SHA-1 debug dan rilis bisa berbeda.
2. Buat OAuth client ID tipe **Web application**; nilainya dipakai pada
   `GOOGLE_SERVER_CLIENT_ID` di atas dan `GOOGLE_CLIENT_ID` di backend.
3. Di halaman OAuth consent screen (mode Testing), tambahkan akun Google yang
   akan diuji ke daftar **Test users**.
4. Tidak perlu `google-services.json` atau plugin Firebase untuk alur ini.
   `minSdk` efektif `flutter.minSdkVersion` = 24, memenuhi syarat
   `google_sign_in` 7.2.0.

Setelah logout dari JaFun, aplikasi memanggil `signOut` Google agar pemilih
akun muncul lagi saat masuk berikutnya. Akun Google baru diarahkan ke layar
**Lengkapi Profil** (nama, sekolah, kelas, NISN) sebelum ke dashboard siswa.

### Lupa / reset kata sandi

Tautan **Lupa kata sandi?** tersedia di login siswa dan login guru. Alur:
masukkan email -> backend selalu membalas pesan netral -> masukkan kode 6 digit
dan kata sandi baru -> sukses kembali ke halaman login. Kode reset berlaku
10 menit dan tombol kirim ulang terkunci 60 detik.

## Menjalankan tes

Jenis tes yang tersedia di folder `frontend/`:

- `test/aksara_*_test.dart` dan `test/data/`: unit test (tanpa model nyata).
- `test/widget/`: widget test halaman Welcome, Login Siswa, dan Tulis Aksara
  (memakai model palsu, tanpa jaringan).
- `integration_test/`: integration test alur Tulis Aksara dengan model nyata
  (`assets/model/crnn_aksara.tflite`) di perangkat/emulator.

Perintah:

```bash
flutter test                       # semua unit + widget test
flutter test test/widget           # khusus widget test
flutter test test/aksara_ke_latin_test.dart  # satu berkas tes
flutter test integration_test -d <id_perangkat>  # integration test
```

Catatan:

- Integration test membutuhkan perangkat/emulator Android atau desktop yang
  terhubung (`flutter devices`) karena menjalankan model LiteRT sungguhan dan
  merender kanvas; tes ini tidak memanggil backend dan tidak mengirim skor.
- Di Windows tanpa compiler MSVC, `flutter test` bisa gagal sebelum kompilasi
  karena hook native `pdfium_dart` (dependensi `pdfrx`) tidak bisa dibangun.
  Itu keterbatasan lingkungan, bukan kegagalan tes.

### HP fisik lewat USB

`10.0.2.2` **hanya** berlaku di emulator Android; dari HP fisik alamat itu
tidak bisa dijangkau (permintaan akan menggantung sampai timeout). Gunakan
port forwarding `adb reverse` supaya `localhost` di HP diarahkan ke laptop:

```bash
adb devices                                   # pastikan HP terdeteksi
adb reverse tcp:3001 tcp:3001                 # ulangi setiap HP dicolok/reboot
flutter run -d <device-id> \
  --dart-define=API_BASE_URL=http://localhost:3001
```

Catatan:

- USB debugging harus aktif dan kabel mendukung transfer data.
- `adb reverse` hilang saat kabel dicabut atau HP reboot; jalankan ulang
  sebelum aplikasi dibuka.
- Alternatif tanpa `adb reverse`: pakai IP laptop di Wi-Fi yang sama, misalnya
  `--dart-define=API_BASE_URL=http://192.168.1.10:3001`, dan pastikan firewall
  mengizinkan port 3001.
- Jika koneksi gagal, aplikasi menampilkan alamat server yang dipakai beserta
  petunjuk singkat, dan berhenti menunggu setelah 15 detik.

## Akun demo

| Peran | Kredensial |
| --- | --- |
| Siswa | NISN `9998887776`, sandi `rahasia123` |
| Guru | `demo.guru@jafun.test`, sandi `rahasia123` |

Akun demo dibuat lewat halaman registrasi; silakan daftar akun baru bila perlu.

## Dashboard admin (web)

Dashboard admin sekarang aplikasi web terpisah dengan entry point
`lib/main_admin.dart`; tombol dan jalur admin sudah dihapus dari APK
siswa/guru (`lib/main.dart`).

Jalankan lokal di Chrome (backend lokal):

```bash
flutter run -d chrome -t lib/main_admin.dart \
  --dart-define=API_BASE_URL=http://localhost:3001
```

Build release web admin:

```bash
flutter build web -t lib/main_admin.dart --release \
  --dart-define=API_BASE_URL=https://jafun.onrender.com
```

Hasil build ada di `build/web`. `API_BASE_URL` wajib diisi URL backend HTTPS
yang bisa dijangkau dari browser (jangan memakai `10.0.2.2`); jangan menaruh
rahasia/API key di kode web karena semuanya publik.

Deploy folder `build/web`:

- **Netlify**: publish directory `build/web` (atau drag-and-drop folder
  tersebut). File `web/_redirects` (`/*  /index.html  200`) ikut tersalin ke
  `build/web/_redirects` untuk fallback SPA.
- **Vercel**: jadikan `build/web` sebagai output directory, atau deploy folder
  tersebut lewat Vercel CLI. `vercel.json` di folder `frontend/` berisi rewrite
  semua rute ke `/index.html`; salin juga ke `build/web` bila deploy langsung
  dari folder hasil build.

Setelah deploy, pastikan backend mengizinkan origin web admin (CORS) dan
alamat `API_BASE_URL` dapat diakses dari internet. Sesi non-admin yang
tersimpan di browser akan dibersihkan dan diarahkan ke `AdminLoginScreen`.

## Struktur singkat

- `lib/services/api_client.dart` — HTTP client, penyimpanan JWT (`shared_preferences`).
- `lib/services/jafun_api.dart` — semua endpoint backend bertipe jelas.
- `lib/screens/auth/` — login/register siswa (NISN) dan guru (email).
- `lib/screens/dashboard/` — beranda, belajar, game, peringkat, chatbot siswa.
- `lib/screens/dashboard_guru/` — dashboard guru dan Smart Board.

## Catatan

- Backend memakai JWT dengan masa berlaku 7 hari.
- Chatbot memanggil backend `/chatbot/tanya`; bila layanan AI eksternal
  sedang sibuk, backend mengembalikan jawaban fallback.
