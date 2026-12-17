-- Kelas milik guru + keanggotaan siswa lewat kode 6 karakter.
CREATE TABLE "kelas_guru" (
    "id" TEXT NOT NULL,
    "nama" TEXT NOT NULL,
    "kode" TEXT NOT NULL,
    "guruId" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "kelas_guru_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "anggota_kelas" (
    "id" TEXT NOT NULL,
    "kelasId" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "joinedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "anggota_kelas_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "kelas_guru_kode_key" ON "kelas_guru"("kode");
CREATE INDEX "kelas_guru_guruId_idx" ON "kelas_guru"("guruId");
CREATE UNIQUE INDEX "anggota_kelas_userId_key" ON "anggota_kelas"("userId");
CREATE INDEX "anggota_kelas_kelasId_idx" ON "anggota_kelas"("kelasId");

ALTER TABLE "kelas_guru" ADD CONSTRAINT "kelas_guru_guruId_fkey" FOREIGN KEY ("guruId") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "anggota_kelas" ADD CONSTRAINT "anggota_kelas_kelasId_fkey" FOREIGN KEY ("kelasId") REFERENCES "kelas_guru"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "anggota_kelas" ADD CONSTRAINT "anggota_kelas_userId_fkey" FOREIGN KEY ("userId") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
