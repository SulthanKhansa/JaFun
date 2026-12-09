/* eslint-disable */
// Seed data modul aksara + master lencana.
// Jalankan: npm run db:seed
const { PrismaClient } = require('@prisma/client');

const prisma = new PrismaClient();

const modul = [
  {
    slug: 'aksara-nglegena',
    judul: 'Aksara Nglegena',
    deskripsi: '20 aksara dasar (Ha, Na, Ca, Ra, Ka...)',
    urutan: 1,
    aksara: [
      ['ꦲ', 'Ha'],
      ['ꦤ', 'Na'],
      ['ꦕ', 'Ca'],
      ['ꦫ', 'Ra'],
      ['ꦏ', 'Ka'],
      ['ꦢ', 'Da'],
      ['ꦠ', 'Ta'],
      ['ꦱ', 'Sa'],
      ['ꦮ', 'Wa'],
      ['ꦭ', 'La'],
      ['ꦥ', 'Pa'],
      ['ꦝ', 'Dha'],
      ['ꦗ', 'Ja'],
      ['ꦪ', 'Ya'],
      ['ꦚ', 'Nya'],
      ['ꦩ', 'Ma'],
      ['ꦒ', 'Ga'],
      ['ꦧ', 'Ba'],
      ['ꦛ', 'Tha'],
      ['ꦔ', 'Nga'],
    ],
  },
  {
    slug: 'aksara-pasangan',
    judul: 'Aksara Pasangan',
    deskripsi: 'Aksara untuk mematikan vokal',
    urutan: 2,
    aksara: [
      ['\uA98F\uA9C0\uA9A4', 'Na'],
      ['\uA98F\uA9C0\uA995', 'Ca'],
      ['\uA98F\uA9C0\uA9A2', 'Da'],
      ['\uA98F\uA9C0\uA9A0', 'Ta'],
      ['\uA98F\uA9C0\uA9B1', 'Sa'],
      ['\uA98F\uA9C0\uA9AE', 'Wa'],
      ['\uA98F\uA9C0\uA9AD', 'La'],
      ['\uA98F\uA9C0\uA9A5', 'Pa'],
      ['\uA98F\uA9C0\uA9A9', 'Ma'],
    ],
  },
  {
    slug: 'sandhangan',
    judul: 'Sandhangan',
    deskripsi: 'Tanda vokal (Swara, Panyigeg, Wyanjana)',
    urutan: 3,
    aksara: [
      ['\uA9B2\uA9B6', 'Hi'],
      ['\uA9B2\uA9B8', 'Hu'],
      ['\uA9B2\uA9BC', 'Hê'],
      ['\uA9B2\uA9BA', 'Hé'],
      ['\uA9B2\uA9BA\uA9B4', 'Ho'],
      ['\uA9B2\uA982', 'Har'],
      ['\uA9B2\uA981', 'Hang'],
      ['\uA9B2\uA983', 'Hah'],
      ['\uA9B2\uA9C0', 'H'],
    ],
  },
  {
    slug: 'angka-jawa',
    judul: 'Angka Jawa',
    deskripsi: 'Aksara wilangan 0 - 9',
    urutan: 4,
    aksara: [
      ['\uA9D0', '0'],
      ['\uA9D1', '1'],
      ['\uA9D2', '2'],
      ['\uA9D3', '3'],
      ['\uA9D4', '4'],
      ['\uA9D5', '5'],
      ['\uA9D6', '6'],
      ['\uA9D7', '7'],
      ['\uA9D8', '8'],
      ['\uA9D9', '9'],
    ],
  },
];

const badges = [
  {
    kode: 'POIN_PERTAMA',
    judul: 'Poin Pertama',
    deskripsi: 'Kumpulkan 100 poin',
    ikon: 'star_rounded',
    warna: '#FFB400',
  },
  {
    kode: 'MASTER_AKSARA',
    judul: 'Master Aksara',
    deskripsi: 'Selesaikan 20 aksara',
    ikon: 'school_rounded',
    warna: '#6BCB77',
  },
  {
    kode: 'RAJIN_BELAJAR',
    judul: 'Rajin Belajar',
    deskripsi: '5 hari beruntun',
    ikon: 'whatshot_rounded',
    warna: '#FF8B73',
  },
];

async function main() {
  for (const item of modul) {
    const created = await prisma.module.upsert({
      where: { slug: item.slug },
      update: { judul: item.judul, deskripsi: item.deskripsi, urutan: item.urutan },
      create: {
        slug: item.slug,
        judul: item.judul,
        deskripsi: item.deskripsi,
        urutan: item.urutan,
      },
    });

    for (let i = 0; i < item.aksara.length; i++) {
      const [aksara, latin] = item.aksara[i];
      await prisma.aksara.upsert({
        where: { modulId_aksara: { modulId: created.id, aksara } },
        update: { latin, urutan: i + 1 },
        create: { modulId: created.id, aksara, latin, urutan: i + 1 },
      });
    }
  }

  for (const badge of badges) {
    await prisma.badge.upsert({
      where: { kode: badge.kode },
      update: badge,
      create: badge,
    });
  }

  console.log('Seed selesai: modul + lencana siap.');
}

main()
  .catch((error) => {
    console.error(error);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
