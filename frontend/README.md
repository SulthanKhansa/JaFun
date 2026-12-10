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

## Akun demo

| Peran | Kredensial |
| --- | --- |
| Siswa | NISN `9998887776`, sandi `rahasia123` |
| Guru | `demo.guru@jafun.test`, sandi `rahasia123` |

Akun demo dibuat lewat halaman registrasi; silakan daftar akun baru bila perlu.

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
