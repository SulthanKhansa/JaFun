import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'flashcard/flashcard_aksara.dart';

// Palet warna (sesuai dengan file lainnya)
const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);

class DetailModul extends StatelessWidget {
  final String judulModul;
  final Color warnaTema;

  // Constructor untuk menerima data dari halaman Belajar
  const DetailModul({
    super.key,
    required this.judulModul,
    required this.warnaTema,
  });

  // Data contoh aksara, dipilih sesuai modul yang diklik.
  // Kode '\uA9B2' dst adalah kode unicode huruf Jawa.
  List<Map<String, String>> _ambilDaftarAksara() {
    if (judulModul == 'Angka Jawa') {
      return [
        {'aksara': '\uA9D0', 'latin': '0'},
        {'aksara': '\uA9D1', 'latin': '1'},
        {'aksara': '\uA9D2', 'latin': '2'},
        {'aksara': '\uA9D3', 'latin': '3'},
        {'aksara': '\uA9D4', 'latin': '4'},
        {'aksara': '\uA9D5', 'latin': '5'},
        {'aksara': '\uA9D6', 'latin': '6'},
        {'aksara': '\uA9D7', 'latin': '7'},
        {'aksara': '\uA9D8', 'latin': '8'},
        {'aksara': '\uA9D9', 'latin': '9'},
      ];
    } else if (judulModul == 'Sandhangan') {
      // Contoh: huruf Ha + tanda sandhangan
      return [
        {'aksara': '\uA9B2\uA9B6', 'latin': 'Hi'}, // wulu
        {'aksara': '\uA9B2\uA9B8', 'latin': 'Hu'}, // suku
        {'aksara': '\uA9B2\uA9BC', 'latin': 'Hê'}, // pepet
        {'aksara': '\uA9B2\uA9BA', 'latin': 'Hé'}, // taling
        {'aksara': '\uA9B2\uA9BA\uA9B4', 'latin': 'Ho'}, // taling tarung
        {'aksara': '\uA9B2\uA982', 'latin': 'Har'}, // layar
        {'aksara': '\uA9B2\uA981', 'latin': 'Hang'}, // cecak
        {'aksara': '\uA9B2\uA983', 'latin': 'Hah'}, // wignyan
        {'aksara': '\uA9B2\uA9C0', 'latin': 'H'}, // pangkon
      ];
    } else if (judulModul == 'Aksara Pasangan') {
      // Contoh: Ka + pangkon + huruf yang dijadikan pasangan
      return [
        {'aksara': '\uA98F\uA9C0\uA9A4', 'latin': 'Na'},
        {'aksara': '\uA98F\uA9C0\uA995', 'latin': 'Ca'},
        {'aksara': '\uA98F\uA9C0\uA9A2', 'latin': 'Da'},
        {'aksara': '\uA98F\uA9C0\uA9A0', 'latin': 'Ta'},
        {'aksara': '\uA98F\uA9C0\uA9B1', 'latin': 'Sa'},
        {'aksara': '\uA98F\uA9C0\uA9AE', 'latin': 'Wa'},
        {'aksara': '\uA98F\uA9C0\uA9AD', 'latin': 'La'},
        {'aksara': '\uA98F\uA9C0\uA9A5', 'latin': 'Pa'},
        {'aksara': '\uA98F\uA9C0\uA9A9', 'latin': 'Ma'},
      ];
    }

    // Default: Aksara Nglegena (20 huruf dasar)
    return [
      {'aksara': 'ꦲ', 'latin': 'Ha'},
      {'aksara': 'ꦤ', 'latin': 'Na'},
      {'aksara': 'ꦕ', 'latin': 'Ca'},
      {'aksara': 'ꦫ', 'latin': 'Ra'},
      {'aksara': 'ꦏ', 'latin': 'Ka'},
      {'aksara': 'ꦢ', 'latin': 'Da'},
      {'aksara': 'ꦠ', 'latin': 'Ta'},
      {'aksara': 'ꦱ', 'latin': 'Sa'},
      {'aksara': 'ꦮ', 'latin': 'Wa'},
      {'aksara': 'ꦭ', 'latin': 'La'},
      {'aksara': 'ꦥ', 'latin': 'Pa'},
      {'aksara': 'ꦝ', 'latin': 'Dha'},
      {'aksara': 'ꦗ', 'latin': 'Ja'},
      {'aksara': 'ꦪ', 'latin': 'Ya'},
      {'aksara': 'ꦚ', 'latin': 'Nya'},
      {'aksara': 'ꦩ', 'latin': 'Ma'},
      {'aksara': 'ꦒ', 'latin': 'Ga'},
      {'aksara': 'ꦧ', 'latin': 'Ba'},
      {'aksara': 'ꦛ', 'latin': 'Tha'},
      {'aksara': 'ꦔ', 'latin': 'Nga'},
    ];
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> daftarAksara = _ambilDaftarAksara();

    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6), // warna krem, sama dengan ujung atas gradasi
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _kBrown),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          judulModul,
          style: GoogleFonts.baloo2(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: _kOrange,
          ),
        ),
        centerTitle: true,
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
            Positioned(top: -40, right: -40, child: _buildBubble(130, const Color(0xFFFFD966))),
            Positioned(bottom: 60, left: -30, child: _buildBubble(90, const Color(0xFFC8F0C0))),
            Positioned.fill(
              child: SafeArea(
                child: Column(
                  children: [
                    // 1. KARTU INFORMASI
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: _buildInfoCard(),
                    ),

                    // 2. GRID DAFTAR AKSARA
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3, // 3 kolom
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: daftarAksara.length,
                        itemBuilder: (context, index) {
                          final item = daftarAksara[index];
                          return _buildAksaraCard(context, item['aksara']!, item['latin']!);
                        },
                      ),
                    ),

                    // 3. TOMBOL MULAI FLASHCARD
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      child: _buildTombolFlashcard(context),
                    ),
                  ],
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

  // 1. Kartu informasi di atas
  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: warnaTema.withOpacity(0.4), width: 3),
        boxShadow: [BoxShadow(color: warnaTema.withOpacity(0.25), offset: const Offset(0, 5))],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: warnaTema.withOpacity(0.2),
            child: Icon(Icons.touch_app_rounded, color: warnaTema, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Yuk pelajari $judulModul! Ketuk kartu untuk melihat cara bacanya.',
              style: GoogleFonts.baloo2(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.15,
                color: _kBrown,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 2. Satu kotak aksara (ketuk untuk membuka dialog)
  Widget _buildAksaraCard(BuildContext context, String aksara, String latin) {
    return GestureDetector(
      onTap: () {
        // Menampilkan AlertDialog saat kartu diketuk (Modul 5.2.1)
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
              side: BorderSide(color: warnaTema, width: 3),
            ),
            title: Text(
              judulModul,
              textAlign: TextAlign.center,
              style: GoogleFonts.baloo2(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _kOrange,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 130,
                  height: 130,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: warnaTema,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [BoxShadow(color: warnaTema.withOpacity(0.5), offset: const Offset(0, 6))],
                  ),
                  child: Text(
                    aksara,
                    style: GoogleFonts.notoSansJavanese(fontSize: 64, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Dibaca: $latin',
                  style: GoogleFonts.baloo2(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _kBrown,
                  ),
                ),
              ],
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: warnaTema,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text('Tutup', style: GoogleFonts.baloo2(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: warnaTema.withOpacity(0.5), width: 3),
          boxShadow: [BoxShadow(color: warnaTema.withOpacity(0.3), offset: const Offset(0, 5))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              aksara,
              style: GoogleFonts.notoSansJavanese(fontSize: 38, color: warnaTema),
            ),
            const SizedBox(height: 4),
            Text(
              latin,
              style: GoogleFonts.baloo2(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                height: 1.0,
                color: _kBrown,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 3. Tombol besar: ElevatedButton dibungkus Container agar punya bayangan tebal
  Widget _buildTombolFlashcard(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Color(0xFFC98A00), offset: Offset(0, 5))],
      ),
      child: ElevatedButton.icon(
        onPressed: () {
          // Navigasi ke halaman kuis flashcard
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const KuisFlashcard()),
          );
        },
        icon: const Icon(Icons.play_circle_fill_rounded, size: 28),
        label: Text(
          'Mulai Uji Flashcard',
          style: GoogleFonts.baloo2(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFFB400),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        ),
      ),
    );
  }
}