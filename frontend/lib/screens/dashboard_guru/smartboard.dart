import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../dashboard/pages/game/tulisaksara.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kBlue = Color(0xFF5AA9F0);
const _kGreen = Color(0xFF6BCB77);

class SmartBoardMode extends StatelessWidget {
  const SmartBoardMode({super.key});

  @override
  Widget build(BuildContext context) {
    // Daftar siswa contoh
    final List<Map<String, dynamic>> siswa = [
      {'nama': 'Bima', 'warna': _kOrange},
      {'nama': 'Siti', 'warna': _kBlue},
      {'nama': 'Andi', 'warna': _kGreen},
      {'nama': 'Rina', 'warna': Colors.purple},
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6),
      appBar: AppBar(
        title: Text(
          'Pilih Siswa (Mode Smart Board)',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.bold, color: _kOrange),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _kBrown),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text(
              'Siapa yang mau maju bermain?',
              style: GoogleFonts.baloo2(fontSize: 28, fontWeight: FontWeight.bold, color: _kBrown),
            ),
            const SizedBox(height: 40),

            // Grid kartu nama siswa
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(20),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 20,
                  mainAxisSpacing: 20,
                  childAspectRatio: 1.2,
                ),
                itemCount: siswa.length,
                itemBuilder: (context, index) {
                  final data = siswa[index];
                  return GestureDetector(
                    onTap: () {
                      // Dialog konfirmasi saat siswa dipilih.
                      // Parameter dialog dinamai dialogContext supaya tidak tertukar
                      // dengan context halaman ini.
                      showDialog(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          title: Text(
                            'Siap Bermain, ${data['nama']}?',
                            style: GoogleFonts.baloo2(fontWeight: FontWeight.bold),
                          ),
                          content: Text(
                            'Poin yang kamu dapatkan akan masuk ke akunmu.',
                            style: GoogleFonts.baloo2(),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              child: const Text('Batal'),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                // 1. Tutup dialog dulu
                                Navigator.pop(dialogContext);
                                // 2. Buka halaman Tulis Aksara dalam mode Smart Board:
                                //    langsung tulis di layar (tanpa kamera) dan
                                //    menampilkan nama siswa yang sedang giliran
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => TulisAksaraPage(
                                      modeSmartBoard: true,
                                      namaSiswa: data['nama'],
                                    ),
                                  ),
                                );
                              },
                              child: const Text('Mulai!'),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: data['warna'], width: 3),
                        boxShadow: [
                          BoxShadow(color: data['warna'].withOpacity(0.3), offset: const Offset(0, 6)),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundColor: data['warna'].withOpacity(0.2),
                            child: Icon(Icons.face, size: 50, color: data['warna']),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            data['nama'],
                            style: GoogleFonts.baloo2(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: _kBrown,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}