<p align="center">
  <a href="http://nestjs.com/" target="blank"><img src="https://nestjs.com/img/logo-small.svg" width="120" alt="Nest Logo" /></a>
</p>

[circleci-image]: https://img.shields.io/circleci/build/github/nestjs/nest/master?token=abc123def456
[circleci-url]: https://circleci.com/gh/nestjs/nest

  <p align="center">A progressive <a href="http://nodejs.org" target="_blank">Node.js</a> framework for building efficient and scalable server-side applications.</p>
    <p align="center">
<a href="https://www.npmjs.com/~nestjscore" target="_blank"><img src="https://img.shields.io/npm/v/@nestjs/core.svg" alt="NPM Version" /></a>
<a href="https://www.npmjs.com/~nestjscore" target="_blank"><img src="https://img.shields.io/npm/l/@nestjs/core.svg" alt="Package License" /></a>
<a href="https://www.npmjs.com/~nestjscore" target="_blank"><img src="https://img.shields.io/npm/dm/@nestjs/common.svg" alt="NPM Downloads" /></a>
<a href="https://circleci.com/gh/nestjs/nest" target="_blank"><img src="https://img.shields.io/circleci/build/github/nestjs/nest/master" alt="CircleCI" /></a>
<a href="https://discord.gg/G7Qnnhy" target="_blank"><img src="https://img.shields.io/badge/discord-online-brightgreen.svg" alt="Discord"/></a>
<a href="https://opencollective.com/nest#backer" target="_blank"><img src="https://opencollective.com/nest/backers/badge.svg" alt="Backers on Open Collective" /></a>
<a href="https://opencollective.com/nest#sponsor" target="_blank"><img src="https://opencollective.com/nest/sponsors/badge.svg" alt="Sponsors on Open Collective" /></a>
  <a href="https://paypal.me/kamilmysliwiec" target="_blank"><img src="https://img.shields.io/badge/Donate-PayPal-ff3f59.svg" alt="Donate us"/></a>
    <a href="https://opencollective.com/nest#sponsor"  target="_blank"><img src="https://img.shields.io/badge/Support%20us-Open%20Collective-41B883.svg" alt="Support us"></a>
  <a href="https://twitter.com/nestframework" target="_blank"><img src="https://img.shields.io/twitter/follow/nestframework.svg?style=social&label=Follow" alt="Follow us on Twitter"></a>
</p>
  <!--[![Backers on Open Collective](https://opencollective.com/nest/backers/badge.svg)](https://opencollective.com/nest#backer)
  [![Sponsors on Open Collective](https://opencollective.com/nest/sponsors/badge.svg)](https://opencollective.com/nest#sponsor)-->

## Description

[Nest](https://github.com/nestjs/nest) framework TypeScript starter repository.

## Project setup

```bash
$ npm install
```

## Compile and run the project

```bash
# development
$ npm run start

# watch mode
$ npm run start:dev

# production mode
$ npm run start:prod
```

## Run tests

```bash
# unit tests
$ npm run test

# e2e tests
$ npm run test:e2e

# test coverage
$ npm run test:cov
```

## Autentikasi: reset kata sandi dan masuk dengan Google

Semua kode OTP disimpan dalam bentuk hash (bcrypt). Kolom `OtpCode.tujuan`
(`VERIFIKASI` / `RESET`) memisahkan kode verifikasi pendaftaran dan kode reset
kata sandi; kode dari satu tujuan tidak bisa dipakai untuk tujuan lain.

`POST /auth/login/siswa`, `/auth/login/guru`, dan `POST /auth/google`
dibatasi **120 permintaan per menit per IP**; `POST /auth/login/admin`,
`POST /auth/lupa-password`, `POST /auth/reset-password`,
`POST /auth/register/siswa`, `/auth/register/guru`, `POST /auth/verify-otp`,
dan `POST /auth/otp/kirim-ulang` dibatasi **10 permintaan per menit per IP**
memakai `@nestjs/throttler` (melebihi batas -> `429`). Server memasang
`trust proxy` agar IP klien asli di belakang Render yang dihitung.

Login dibatasi per **email + IP**: 5 percobaan gagal untuk pasangan email+IP
mengunci pasangan itu selama 5 menit (`429` dengan pesan netral), sementara
email lain dari IP yang sama dan login sah email itu dari IP lain tetap bisa
masuk. Sebagai pengaman brute force terdistribusi, total 30 kegagalan per email
dari banyak IP dalam 1 jam mengunci email itu sementara selama 15 menit
(`429`).

Kunci perangkat/sesi memakai role dari database: `JwtAuthGuard` mengambil
`role` dan `nama` pada query yang sama dengan `passwordChangedAt`; bila role di
database berbeda dari role di token, token ditolak `401`.

### Rate limit per pengguna (setelah `JwtAuthGuard`)

| Endpoint | Batas |
| --- | --- |
| `POST /chatbot/tanya` | 15/menit dan 150/hari per user |
| `POST /game/score` | 30/menit per user |
| `POST /siswa/me/gabung-kelas` | 10/menit per user |
| `POST /flashcard/progress` | 120/menit per user |
| `POST /materi` (unggah) | 10/jam per user |

Melebihi batas -> `429` dengan pesan `"Terlalu banyak permintaan. Coba lagi beberapa saat lagi."`.
Penanda adalah `req.user.sub` (fallback IP bila anonim).

### `POST /auth/register/guru`

Request: `{ "nama", "email", "sekolah", "password" }`

- Tidak langsung memberi token. Akun dibuat dengan `role = GURU` dan
  `emailVerified = false`, kode OTP 6 digit dikirim ke email.
- Sukses: `200 { "email": "...", "butuhVerifikasi": true, "pesan": "Kode verifikasi sudah dikirim ke email kamu." }`
- `POST /auth/login/guru` menolak akun yang belum terverifikasi dengan
  `403 "Email belum diverifikasi. Masukkan kode yang dikirim ke email kamu."`.
- `POST /auth/verify-otp` berlaku untuk siswa maupun guru; sukses mengembalikan
  `accessToken` + `user`.

### `POST /auth/lupa-password`

Request: `{ "email": "siswa@contoh.com" }`

- Selalu `200 { "message": "Jika email terdaftar, kode reset sudah dikirim ke email kamu." }`
  untuk email terdaftar maupun tidak, akun admin, atau saat terkena cooldown.
- Email yang tidak valid ditolak `400` oleh validasi DTO.
- Hanya akun `SISWA`/`GURU` terdaftar yang dikirimi kode 6 digit (berlaku
  10 menit). Batas: 1 kode per 60 detik dan 5 kode per jam per email.

### `POST /auth/reset-password`

Request: `{ "email": "siswa@contoh.com", "kode": "123456", "passwordBaru": "minimal6" }`

- Sukses: `200 { "message": "Kata sandi berhasil direset. Silakan masuk dengan kata sandi baru." }`
- Kode salah/kedaluwarsa/terpakai/percobaan habis: `400` dengan pesan generik
  `"Kode reset tidak valid atau sudah kedaluwarsa."`
- Validasi DTO (`400`): `kode` harus 6 digit angka, `passwordBaru` 6–72 karakter.
- Kode hangus setelah 5 percobaan salah. Akun Google (`passwordHash` null) boleh
  memakai jalur ini untuk menambah kata sandi; `emailVerified` ikut menjadi true.

### `POST /auth/google`

Request: `{ "idToken": "<ID token Google>", "peran": "SISWA" | "GURU" }`
(`peran` opsional; default `SISWA` untuk klien lama)

- ID token diverifikasi server dengan `google-auth-library`
  (`audience = GOOGLE_CLIENT_ID`, `email_verified` wajib true). Email hanya
  diambil dari payload token terverifikasi.
- User yang sudah ada dengan email sama (case-insensitive) ditautkan tanpa
  membuat akun ganda; `emailVerified` diisi true bila belum dan OTP lama
  dihanguskan. Bila akun belum terverifikasi, `passwordHash` dikosongkan.
- User baru dibuat dengan role sesuai `peran` (`SISWA` atau `GURU`) tanpa kata
  sandi. Akun `ADMIN` selalu ditolak.
- Bila `peran` dikirim dan tidak cocok dengan role akun yang ada: `403`
  `"Akun ini terdaftar sebagai siswa. Masuk lewat halaman siswa."` atau
  `"Akun ini terdaftar sebagai guru. Masuk lewat halaman guru."`.
- Sukses: `200 { "accessToken": "...", "user": { ...sama seperti login siswa }, "profilLengkap": boolean }`
- `profilLengkap` untuk `SISWA`: `nama`, `sekolah`, `kelas`, dan `nisn` terisi.
  Untuk `GURU`: `nama` dan `sekolah` terisi.
- `401` bila token tidak valid/kedaluwarsa, email Google belum terverifikasi,
  atau `GOOGLE_CLIENT_ID` belum diset. `403` bila email milik akun `ADMIN` atau
  role tidak cocok dengan `peran`; role tidak cocok membawa body
  `{ "statusCode": 403, "message": "...", "kode": "PERAN_TIDAK_COCOK" }`.

### Kode error mesin pada 403 email belum terverifikasi

`403` saat login siswa, guru, atau admin untuk akun yang `emailVerified = false`
mempertahankan `statusCode` dan `message` serta menambah field
`"kode": "EMAIL_BELUM_VERIFIKASI"`:

```json
{
  "statusCode": 403,
  "message": "Email belum diverifikasi. Masukkan kode yang dikirim ke email kamu.",
  "kode": "EMAIL_BELUM_VERIFIKASI"
}
```

Klien lama tetap membaca `message`/`statusCode`; klien baru dapat memeriksa
`kode`.

### Batas skor game dan poin harian

- Batas skor per game (margin 20% dari aturan game frontend): `BLOCK_BLAST`
  `17.500`, `KETAPEL` `120`, `TULIS_AKSARA` `18`. Skor di atasnya ditolak `400`.
- Durasi minimum relatif skor: `BLOCK_BLAST` maksimal 324 poin/detik,
  `KETAPEL` maksimal 10 poin/detik; terlalu singkat -> `400` (`TULIS_AKSARA`
  dilewati karena durasi klien tetap 30 detik).
- Poin dari game yang menambah `totalPoin` maksimal `5.000` per user per hari
  (WIB). Skor tetap disimpan sebagai riwayat; kelebihannya tidak menambah poin.

### Kuota unggahan materi guru

- Guru: maksimal 30 materi dan total 150 MB per akun; ADMIN dikecualikan.
- Berkas wajib `application/pdf`, maksimal 10 MB, dan 5 byte pertamanya harus
  `%PDF-` (bukan sekadar mimetype dari klien).

### Pembersihan akun belum terverifikasi

Saat start dan setiap 24 jam, server menghapus maksimal 500 akun `SISWA`/`GURU`
dengan `emailVerified = false`, dibuat lebih dari 7 hari lalu, dan tanpa data
belajar (skor game, keanggotaan kelas, chat, flashcard, lencana, materi, kelas
yang diajar). Akun `ADMIN` tidak pernah dihapus. Log hanya mencatat jumlah.

### `PATCH /auth/profil`

Header: `Authorization: Bearer <JWT>` (role `SISWA` atau `GURU`)

Request (minimal satu field): `{ "nama": "...", "sekolah": "...", "kelas": "...", "nisn": "..." }`

- `SISWA`: semua field di atas boleh diperbarui.
- `GURU`: hanya `nama` dan `sekolah`; mengirim `kelas` atau `nisn` ditolak `400`.
- Sukses: `200 { "pesan": "Profil berhasil diperbarui.", "user": { ...data publik user } }`
- `409 { "message": "NISN sudah terdaftar" }` bila NISN sudah dipakai akun lain.
- `400` bila body kosong/tidak valid, `401` tanpa token, `403` untuk role lain (mis. `ADMIN`).

Login email+password untuk akun ber-`passwordHash` null membalas `401` dengan
pesan `"Akun ini masuk lewat Google. Gunakan tombol Masuk dengan Google atau atur kata sandi lewat Lupa kata sandi."`

Migrasi baru: `prisma/migrations/20261218120000_otp_tujuan_reset` (jalankan
`npx prisma migrate deploy`; jangan `migrate reset`).

## Deployment (Neon + Render)

Production berjalan di Render (Node) dengan database Neon (Postgres).
Service dikonfigurasi lewat dashboard Render (bukan `render.yaml`).

### Environment variables

| Variable          | Isi                                                                                   |
| ----------------- | ------------------------------------------------------------------------------------- |
| `DATABASE_URL`    | Neon **pooled**, host mengandung `-pooler`, plus `&pgbouncer=true&connection_limit=1` |
| `DIRECT_URL`      | Neon **direct**, host tanpa `-pooler` (dipakai `prisma migrate`)                      |
| `JWT_SECRET`      | string acak panjang **minimal 32 karakter**, jangan pakai nilai dev/contoh (`openssl rand -base64 48`). Di `NODE_ENV=production` nilai kosong/pendek/contoh membuat aplikasi gagal start. |
| `CHATBOT_URL`     | URL Gradio service chatbot (fallback bila API key kosong)                             |
| `CHATBOT_API_URL` | Endpoint LLM OpenAI-compatible, default `https://api.groq.com/openai/v1`              |
| `CHATBOT_API_KEY` | API key Groq/Gemini/OpenRouter. Kosong = pakai Gradio lama                            |
| `CHATBOT_MODEL`   | Model LLM, default `openai/gpt-oss-120b`                                              |
| `RESEND_API_KEY`  | API key Resend untuk email OTP dan reset kata sandi                              |
| `MAIL_FROM`       | pengirim email, mis. `JaFun <onboarding@resend.dev>`                                  |
| `GOOGLE_CLIENT_ID` | Client ID Web Google Cloud untuk verifikasi ID token login Google                  |
| `CORS_ORIGINS`    | origin web yang diizinkan, pisahkan dengan koma. Kosong = semua origin (peringatan) |
| `NODE_ENV`        | `production` (mengaktifkan validasi `JWT_SECRET` dan menolak secret lemah)             |

`PORT` tidak perlu diisi: Render menyuntikkannya dan `src/main.ts` membacanya.

### Perintah

```bash
# Build + generate Prisma Client
npm ci --include=dev && npx prisma generate && npm run build

# Migrasi database production (pakai DIRECT_URL)
npx prisma migrate deploy

# Seed data awal (idempotent, aman diulang)
npm run db:seed

# Buat / perbarui akun admin dashboard
npm run db:admin -- admin@jafun.test "KataSandiKuat123" "Admin JaFun"

# Jalankan hasil build
npm run start:prod
```

Migrasi dijalankan otomatis di akhir `buildCommand` karena Pre-Deploy Command
hanya tersedia di plan Render berbayar.

### Menjalankan lokal melawan Neon

Timpa env var per-perintah (PowerShell):

```powershell
$env:DATABASE_URL="postgresql://...-pooler.../neondb?sslmode=require&pgbouncer=true&connection_limit=1"
$env:DIRECT_URL="postgresql://.../neondb?sslmode=require"
npm run start:prod
```

Untuk dev harian tetap pakai `docker compose up` (Postgres di `localhost:5435`).

## Observability

In production applications, observability is essential for understanding how your system behaves, detecting issues early, and maintaining reliable performance.

[NestJS Observe](https://observe.nestjs.com) automatically instruments your NestJS application, giving you deep visibility into your system with minimal setup:

- **Distributed tracing:** Follow requests across services and understand how they flow through your system.
- **Waterfall analysis:** Visualize request execution and identify slow operations, bottlenecks, and unexpected delays.
- **Performance analysis:** Analyze application performance in real time and quickly pinpoint areas that need optimization.
- **Metrics:** Track key application and infrastructure metrics to understand system health and performance trends.
- **Logging:** Centralize and correlate logs with traces and other telemetry to make debugging easier.
- **Error tracking:** Detect errors quickly and investigate their root causes with the surrounding context.
- **SLA monitoring:** Track service-level objectives and identify when your application is approaching or exceeding defined thresholds.
- **Alarms and alerts:** Set up alerts for critical errors, performance degradation, SLA violations, and other anomalies so your team can react quickly.

## Resources

Check out a few resources that may come in handy when working with NestJS:

- Visit the [NestJS Documentation](https://docs.nestjs.com) to learn more about the framework.
- For questions and support, please visit our [Discord channel](https://discord.gg/G7Qnnhy).
- To dive deeper and get more hands-on experience, check out our official video [courses](https://courses.nestjs.com/).
- Deploy your application to AWS with the help of [NestJS Mau](https://mau.nestjs.com) in just a few clicks.
- Auto-instrument your application with [NestJS Observer](https://observer.nestjs.com). Distributed tracing, metrics, and logging made easy. Error tracking and performance monitoring for your NestJS applications.
- Visualize your application graph and interact with the NestJS application in real-time using [NestJS Devtools](https://devtools.nestjs.com).
- Need help with your project (part-time to full-time)? Check out our official [enterprise support](https://enterprise.nestjs.com).
- To stay in the loop and get updates, follow us on [X](https://x.com/nestframework) and [LinkedIn](https://linkedin.com/company/nestjs).
- Looking for a job, or have a job to offer? Check out our official [Jobs board](https://jobs.nestjs.com).

## Support

Nest is an MIT-licensed open source project. It can grow thanks to the sponsors and support by the amazing backers. If you'd like to join them, please [read more here](https://docs.nestjs.com/support).

## Stay in touch

- Author - [Kamil Myśliwiec](https://twitter.com/kammysliwiec)
- Website - [https://nestjs.com](https://nestjs.com/)
- Twitter - [@nestframework](https://twitter.com/nestframework)

## License

Nest is [MIT licensed](https://github.com/nestjs/nest/blob/master/LICENSE).
