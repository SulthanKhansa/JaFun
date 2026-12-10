import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import 'flashcard/flashcard_aksara.dart';

// Palet warna (sesuai dengan file lainnya)
const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);

class DetailModul extends StatefulWidget {
  final String slug;
  final String judulModul;
  final Color warnaTema;

  const DetailModul({
    super.key,
    required this.slug,
    required this.judulModul,
    required this.warnaTema,
  });

  @override
  State<DetailModul> createState() => _DetailModulState();
}

class _DetailModulState extends State<DetailModul> {
  List<Map<String, dynamic>> _daftarAksara = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await JafunApi.detailModul(widget.slug);
      final list = (data['aksara'] as List<dynamic>? ?? const [])
          .map((item) => (item as Map).cast<String, dynamic>())
          .toList();
      if (!mounted) return;
      setState(() {
        _daftarAksara = list;
        _loading = false;
      });
    } on ApiException {
      if (!mounted) return;
      setState(() {
        _daftarAksara = _fallbackAksara();
        _loading = false;
      });
    }
  }

  // Data cadangan kalau backend tidak bisa dihubungi.
  List<Map<String, dynamic>> _fallbackAksara() {
    if (widget.judulModul == 'Angka Jawa') {
      return [
        {'id': 0, 'aksara': '\uA9D0', 'latin': '0'},
        {'id': 0, 'aksara': '\uA9D1', 'latin': '1'},
        {'id': 0, 'aksara': '\uA9D2', 'latin': '2'},
        {'id': 0, 'aksara': '\uA9D3', 'latin': '3'},
        {'id': 0, 'aksara': '\uA9D4', 'latin': '4'},
        {'id': 0, 'aksara': '\uA9D5', 'latin': '5'},
        {'id': 0, 'aksara': '\uA9D6', 'latin': '6'},
        {'id': 0, 'aksara': '\uA9D7', 'latin': '7'},
        {'id': 0, 'aksara': '\uA9D8', 'latin': '8'},
        {'id': 0, 'aksara': '\uA9D9', 'latin': '9'},
      ];
    }
    if (widget.judulModul == 'Sandhangan') {
      return [
        {'id': 0, 'aksara': '\uA9B2\uA9B6', 'latin': 'Hi'},
        {'id': 0, 'aksara': '\uA9B2\uA9B8', 'latin': 'Hu'},
        {'id': 0, 'aksara': '\uA9B2\uA9BC', 'latin': 'Hê'},
        {'id': 0, 'aksara': '\uA9B2\uA9BA', 'latin': 'Hé'},
        {'id': 0, 'aksara': '\uA9B2\uA9BA\uA9B4', 'latin': 'Ho'},
        {'id': 0, 'aksara': '\uA9B2\uA982', 'latin': 'Har'},
        {'id': 0, 'aksara': '\uA9B2\uA981', 'latin': 'Hang'},
        {'id': 0, 'aksara': '\uA9B2\uA983', 'latin': 'Hah'},
        {'id': 0, 'aksara': '\uA9B2\uA9C0', 'latin': 'H'},
      ];
    }
    if (widget.judulModul == 'Aksara Pasangan') {
      return [
        {'id': 0, 'aksara': '\uA98F\uA9C0\uA9A4', 'latin': 'Na'},
        {'id': 0, 'aksara': '\uA98F\uA9C0\uA995', 'latin': 'Ca'},
        {'id': 0, 'aksara': '\uA98F\uA9C0\uA9A2', 'latin': 'Da'},
        {'id': 0, 'aksara': '\uA98F\uA9C0\uA9A0', 'latin': 'Ta'},
        {'id': 0, 'aksara': '\uA98F\uA9C0\uA9B1', 'latin': 'Sa'},
        {'id': 0, 'aksara': '\uA98F\uA9C0\uA9AE', 'latin': 'Wa'},
        {'id': 0, 'aksara': '\uA98F\uA9C0\uA9AD', 'latin': 'La'},
        {'id': 0, 'aksara': '\uA98F\uA9C0\uA9A5', 'latin': 'Pa'},
        {'id': 0, 'aksara': '\uA98F\uA9C0\uA9A9', 'latin': 'Ma'},
      ];
    }
    return [
      {'id': 0, 'aksara': 'ꦲ', 'latin': 'Ha'},
      {'id': 0, 'aksara': 'ꦤ', 'latin': 'Na'},
      {'id': 0, 'aksara': 'ꦕ', 'latin': 'Ca'},
      {'id': 0, 'aksara': 'ꦫ', 'latin': 'Ra'},
      {'id': 0, 'aksara': 'ꦏ', 'latin': 'Ka'},
      {'id': 0, 'aksara': 'ꦢ', 'latin': 'Da'},
      {'id': 0, 'aksara': 'ꦠ', 'latin': 'Ta'},
      {'id': 0, 'aksara': 'ꦱ', 'latin': 'Sa'},
      {'id': 0, 'aksara': 'ꦮ', 'latin': 'Wa'},
      {'id': 0, 'aksara': 'ꦭ', 'latin': 'La'},
      {'id': 0, 'aksara': 'ꦥ', 'latin': 'Pa'},
      {'id': 0, 'aksara': 'ꦝ', 'latin': 'Dha'},
      {'id': 0, 'aksara': 'ꦗ', 'latin': 'Ja'},
      {'id': 0, 'aksara': 'ꦪ', 'latin': 'Ya'},
      {'id': 0, 'aksara': 'ꦚ', 'latin': 'Nya'},
      {'id': 0, 'aksara': 'ꦩ', 'latin': 'Ma'},
      {'id': 0, 'aksara': 'ꦒ', 'latin': 'Ga'},
      {'id': 0, 'aksara': 'ꦧ', 'latin': 'Ba'},
      {'id': 0, 'aksara': 'ꦛ', 'latin': 'Tha'},
      {'id': 0, 'aksara': 'ꦔ', 'latin': 'Nga'},
    ];
  }

  String get judulModul => widget.judulModul;
  Color get warnaTema => widget.warnaTema;

  @override
  Widget build(BuildContext context) {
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
                      child: _loading
                          ? const Center(child: CircularProgressIndicator())
                          : GridView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3, // 3 kolom
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 14,
                                childAspectRatio: 0.85,
                              ),
                              itemCount: _daftarAksara.length,
                              itemBuilder: (context, index) {
                                final item = _daftarAksara[index];
                                return _buildAksaraCard(
                                  context,
                                  item['aksara'] as String? ?? '',
                                  item['latin'] as String? ?? '',
                                );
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
          // Navigasi ke halaman kuis flashcard dengan data aksara modul ini
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => KuisFlashcard(soal: _daftarAksara),
            ),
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