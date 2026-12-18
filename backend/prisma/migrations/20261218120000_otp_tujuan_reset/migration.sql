-- Tujuan OTP (verifikasi pendaftaran vs reset kata sandi) + batas percobaan.
-- Migrasi baru; tidak mengubah migrasi lama.

-- CreateEnum
CREATE TYPE "OtpTujuan" AS ENUM ('VERIFIKASI', 'RESET');

-- AlterTable
ALTER TABLE "otp_codes" ADD COLUMN "tujuan" "OtpTujuan" NOT NULL DEFAULT 'VERIFIKASI';
ALTER TABLE "otp_codes" ADD COLUMN "percobaan" INTEGER NOT NULL DEFAULT 0;

-- CreateIndex
CREATE INDEX "otp_codes_userId_tujuan_createdAt_idx" ON "otp_codes"("userId", "tujuan", "createdAt");
