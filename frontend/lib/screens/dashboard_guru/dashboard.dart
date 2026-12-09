import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'smartboard.dart'; // Pastikan path ini sesuai dengan file Smart Board kamu

// Palet warna (sama dengan halaman siswa)
const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kGreen = Color(0xFF6BCB77);
const _kGreenDark = Color(0xFF3FA34D);
const _kBlue = Color(0xFF5AA9F0);
const _kBlueDark = Color(0xFF2B75B8);
const _kRed = Color(0xFFFF8B73);

class DashboardGuru extends StatelessWidget {
  const DashboardGuru({super.key});

  @override
  Widget build(BuildContext context) {
    // Data contoh siswa (label dari sistem leveling)
    final List<Map<String, dynamic>> daftarSiswa = [
      {'nama': 'Bima Santoso', 'skor': 1250, 'label': 'Mahir'},
      {'nama': 'Siti Aminah', 'skor': 950, 'label': 'Ceroboh'},
      {'nama': 'Andi Wijaya', 'skor': 600, 'label': 'Butuh Bimbingan'},
      {'nama': 'Rina Putri', 'skor': 1100, 'label': 'Mahir'},
    ];

    // Data contoh materi
    final List<Map<String, dynamic>> daftarMateri = [
      {'judul': 'Aksara Nglegena', 'tipe': 'Flashcard & Kuis', 'progress': '20/20'},
      {'judul': 'Tebak Hewan Jawa', 'tipe': 'Minigame', 'progress': 'Selesai'},
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6), // sama dengan ujung atas gradasi
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Dashboard Guru',
          style: GoogleFonts.baloo2(fontSize: 26, fontWeight: FontWeight.w800, color: _kOrange),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: _kBrown),
            onPressed: () => Navigator.pop(context), // kembali ke Welcome
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF3D6), Color(0xFFFFE3D3)],
          ),
        ),
        // Stack: lingkaran dekorasi di belakang, isi halaman di depan
        child: Stack(
          children: [
            Positioned(top: -40, right: -40, child: _buildBubble(130, const Color(0xFFBFE0FF))),
            Positioned(bottom: 40, left: -30, child: _buildBubble(90, const Color(0xFFFFD966))),
            Positioned.fill(
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. SAPAAN
                      Text(
                        'Halo, Bu Rina!',
                        style: GoogleFonts.baloo2(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                          color: _kBrown,
                        ),
                      ),
                      Text(
                        'Siap mengajar hari ini?',
                        style: GoogleFonts.baloo2(fontSize: 16, color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 20),

                      // 2. STATISTIK KELAS
                      Row(
                        children: [
                          Expanded(child: _buildStatCard('Total Siswa', '28', Icons.groups_rounded, _kBlue)),
                          const SizedBox(width: 12),
                          Expanded(child: _buildStatCard('Rata-rata Kelas', '85', Icons.bar_chart_rounded, _kGreen)),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // 3. AKSI CEPAT
                      _buildJudulBagian('Aksi Cepat', null),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildActionButton(
                              title: 'Mulai Kelas',
                              subtitle: 'Mode Smart Board',
                              icon: Icons.tv_rounded,
                              color: const Color(0xFFFFB400),
                              shadow: const Color(0xFFC98A00),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const SmartBoardMode()),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildActionButton(
                              title: 'Unggah Materi',
                              subtitle: 'Tambah modul baru',
                              icon: Icons.upload_file_rounded,
                              color: _kBlue,
                              shadow: _kBlueDark,
                              onTap: () => _showUploadDialog(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // 4. PANTAUAN SISWA (label hasil leveling)
                      _buildJudulBagian('Pantauan Siswa', 'Lihat Semua'),
                      const SizedBox(height: 12),
                      ListView.builder(
                        shrinkWrap: true, // agar bisa di dalam SingleChildScrollView
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: daftarSiswa.length,
                        itemBuilder: (context, index) {
                          final siswa = daftarSiswa[index];
                          return _buildStudentCard(siswa['nama'], siswa['skor'], siswa['label']);
                        },
                      ),
                      const SizedBox(height: 12),

                      // 5. MATERI PEMBELAJARAN
                      _buildJudulBagian('Materi Pembelajaran', null),
                      const SizedBox(height: 12),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: daftarMateri.length,
                        itemBuilder: (context, index) {
                          final materi = daftarMateri[index];
                          return _buildMaterialCard(materi['judul'], materi['tipe'], materi['progress']);
                        },
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Lingkaran dekorasi
  Widget _buildBubble(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withOpacity(0.4), shape: BoxShape.circle),
    );
  }

  // Judul bagian, dengan teks kecil di kanan (boleh kosong)
  Widget _buildJudulBagian(String judul, String? aksi) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          judul,
          style: GoogleFonts.baloo2(fontSize: 22, fontWeight: FontWeight.w800, color: _kBrown),
        ),
        if (aksi != null)
          Text(
            aksi,
            style: GoogleFonts.baloo2(fontSize: 14, fontWeight: FontWeight.w800, color: _kOrange),
          ),
      ],
    );
  }

  // Kartu statistik
  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.4), width: 3),
        boxShadow: [BoxShadow(color: color.withOpacity(0.3), offset: const Offset(0, 5))],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: color.withOpacity(0.2),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.baloo2(fontSize: 13, height: 1.0, color: Colors.grey.shade600),
                ),
                Text(
                  value,
                  style: GoogleFonts.baloo2(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Tombol aksi cepat (bayangan tebal di bawah = efek 3D)
  Widget _buildActionButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color shadow,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.7), width: 3),
          boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.white, size: 36),
            const SizedBox(height: 12),
            Text(
              title,
              style: GoogleFonts.baloo2(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                height: 1.1,
                color: Colors.white,
              ),
            ),
            Text(
              subtitle,
              style: GoogleFonts.baloo2(fontSize: 13, height: 1.1, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  // Kartu siswa dengan label hasil leveling
  Widget _buildStudentCard(String nama, int skor, String label) {
    // Warna dan ikon label mengikuti hasil leveling
    Color labelColor;
    IconData labelIcon;
    if (label == 'Mahir') {
      labelColor = _kGreenDark;
      labelIcon = Icons.workspace_premium_rounded;
    } else if (label == 'Ceroboh') {
      labelColor = _kOrange;
      labelIcon = Icons.bolt_rounded;
    } else {
      labelColor = _kRed;
      labelIcon = Icons.support_agent_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: labelColor.withOpacity(0.35), width: 3),
        boxShadow: [BoxShadow(color: labelColor.withOpacity(0.2), offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: labelColor.withOpacity(0.2),
            child: Icon(Icons.face_rounded, color: labelColor, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nama,
                  style: GoogleFonts.baloo2(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: _kBrown,
                  ),
                ),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Color(0xFFFFB400), size: 18),
                    const SizedBox(width: 4),
                    Text(
                      '$skor Poin',
                      style: GoogleFonts.baloo2(fontSize: 13, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Label hasil leveling
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: labelColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(labelIcon, size: 16, color: labelColor),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: GoogleFonts.baloo2(fontSize: 12, fontWeight: FontWeight.w800, color: labelColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Kartu materi
  Widget _buildMaterialCard(String judul, String tipe, String progress) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _kBlue.withOpacity(0.35), width: 3),
        boxShadow: [BoxShadow(color: _kBlue.withOpacity(0.2), offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _kBlue,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [BoxShadow(color: _kBlueDark, offset: Offset(0, 3))],
            ),
            child: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: GoogleFonts.baloo2(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: _kBrown,
                  ),
                ),
                Text(
                  tipe,
                  style: GoogleFonts.baloo2(fontSize: 13, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          Text(
            progress,
            style: GoogleFonts.baloo2(fontSize: 16, fontWeight: FontWeight.w800, color: _kGreenDark),
          ),
        ],
      ),
    );
  }

  // Dialog untuk simulasi unggah materi (AlertDialog - Modul 5.2.1)
  void _showUploadDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: const BorderSide(color: Color(0xFFFFD966), width: 3),
          ),
          title: Text(
            'Unggah Materi Baru',
            style: GoogleFonts.baloo2(fontSize: 22, fontWeight: FontWeight.w800, color: _kOrange),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Kolom judul (TextField - Modul 5.2.3)
              TextField(
                decoration: InputDecoration(
                  labelText: 'Judul Materi',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
              const SizedBox(height: 12),
              // Area pilih file
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCEEFF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF9CC4F0), width: 2.5),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.cloud_upload_rounded, size: 44, color: _kBlue),
                    const SizedBox(height: 6),
                    Text(
                      'Pilih File (PDF/Gambar)',
                      style: GoogleFonts.baloo2(fontSize: 15, color: _kBrown),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Batal', style: GoogleFonts.baloo2(fontSize: 16, color: Colors.grey.shade700)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                // SnackBar (Modul 5.2.2)
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Materi berhasil diunggah!'),
                    backgroundColor: _kGreen,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFB400),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text('Unggah', style: GoogleFonts.baloo2(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
          ],
        );
      },
    );
  }
}