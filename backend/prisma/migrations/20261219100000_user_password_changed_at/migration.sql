-- Sesi JWT yang diterbitkan sebelum reset kata sandi tidak boleh berlaku lagi.
ALTER TABLE "users" ADD COLUMN "passwordChangedAt" TIMESTAMP(3);
