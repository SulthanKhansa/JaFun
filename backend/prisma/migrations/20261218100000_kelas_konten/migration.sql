-- Siswa boleh bergabung di beberapa kelas guru.
DROP INDEX "anggota_kelas_userId_key";
CREATE UNIQUE INDEX "anggota_kelas_userId_kelasId_key" ON "anggota_kelas"("userId", "kelasId");
CREATE INDEX "anggota_kelas_userId_idx" ON "anggota_kelas"("userId");

-- Flashcard dan modul milik kelas guru.
ALTER TABLE "flashcard_sets" ADD COLUMN "kelasId" TEXT;
ALTER TABLE "materials" ADD COLUMN "kelasId" TEXT;
ALTER TABLE "materials" ADD COLUMN "ownerId" TEXT;

CREATE INDEX "flashcard_sets_kelasId_idx" ON "flashcard_sets"("kelasId");
CREATE INDEX "materials_kelasId_idx" ON "materials"("kelasId");
CREATE INDEX "materials_ownerId_idx" ON "materials"("ownerId");

ALTER TABLE "flashcard_sets" ADD CONSTRAINT "flashcard_sets_kelasId_fkey" FOREIGN KEY ("kelasId") REFERENCES "kelas_guru"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "materials" ADD CONSTRAINT "materials_kelasId_fkey" FOREIGN KEY ("kelasId") REFERENCES "kelas_guru"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "materials" ADD CONSTRAINT "materials_ownerId_fkey" FOREIGN KEY ("ownerId") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
