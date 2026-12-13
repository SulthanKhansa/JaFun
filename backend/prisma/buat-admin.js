/* eslint-disable */
// Membuat / memperbarui akun admin.
// Jalankan: npm run db:admin -- admin@jafun.test rahasia123 "Admin JaFun"
const { PrismaClient } = require('@prisma/client');
const bcrypt = require('bcryptjs');

const prisma = new PrismaClient();

async function main() {
  const [email, password, nama = 'Admin JaFun'] = process.argv.slice(2);

  if (!email || !password) {
    console.error(
      'Pemakaian: npm run db:admin -- <email> <password> ["Nama Admin"]',
    );
    process.exit(1);
  }
  if (password.length < 8) {
    console.error('Kata sandi minimal 8 karakter.');
    process.exit(1);
  }

  const passwordHash = await bcrypt.hash(password, 10);
  const admin = await prisma.user.upsert({
    where: { email: email.trim().toLowerCase() },
    update: { passwordHash, role: 'ADMIN', emailVerified: true },
    create: {
      nama: nama.trim(),
      email: email.trim().toLowerCase(),
      passwordHash,
      role: 'ADMIN',
      emailVerified: true,
    },
  });

  console.log(`Admin siap: ${admin.email} (${admin.nama})`);
}

main()
  .catch((error) => {
    console.error(error);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
