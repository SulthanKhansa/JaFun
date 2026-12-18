import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'flashcard_tema.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kKrem = Color(0xFFFFF3D6);

class FlashcardModeScreen extends StatefulWidget {
  const FlashcardModeScreen({
    super.key,
    required this.judul,
    required this.kartu,
  });

  final String judul;
  final List<Map<String, dynamic>> kartu;

  @override
  State<FlashcardModeScreen> createState() => _FlashcardModeScreenState();
}

class _FlashcardModeScreenState extends State<FlashcardModeScreen>
    with SingleTickerProviderStateMixin {
  final Random _random = Random();
  late List<int> _urutan;
  late final AnimationController _flip;
  int _pos = 0;

  @override
  void initState() {
    super.initState();
    _urutan = List.generate(widget.kartu.length, (index) => index);
    _flip = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  bool get _kosong => widget.kartu.isEmpty;

  Map<String, dynamic> get _kartuAktif => widget.kartu[_urutan[_pos]];

  void _balik() {
    if (_flip.isAnimating) return;
    if (_flip.value < 0.5) {
      _flip.forward();
    } else {
      _flip.reverse();
    }
  }

  void _pindah(int delta) {
    if (_kosong) return;
    final tujuan = _pos + delta;
    if (tujuan < 0 || tujuan >= _urutan.length) return;
    setState(() {
      _pos = tujuan;
      _flip.value = 0;
    });
  }

  void _acak() {
    if (_kosong) return;
    setState(() {
      _urutan.shuffle(_random);
      _pos = 0;
      _flip.value = 0;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Urutan kartu diacak.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = temaSet(widget.judul);

    return Scaffold(
      backgroundColor: _kKrem,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _kBrown),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Flashcards',
          style: GoogleFonts.baloo2(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: _kBrown,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Acak',
            onPressed: _kosong ? null : _acak,
            icon: const Icon(Icons.shuffle_rounded, color: _kOrange),
          ),
        ],
      ),
      body: _kosong
          ? Center(
              child: Text(
                'Belum ada kartu untuk dipelajari.',
                style: GoogleFonts.baloo2(color: _kBrown),
              ),
            )
          : Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: (_pos + 1) / _urutan.length,
                            minHeight: 9,
                            backgroundColor: tema.lembut,
                            color: tema.utama,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${_pos + 1} / ${_urutan.length}',
                        style: GoogleFonts.baloo2(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: _kBrown,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: GestureDetector(
                      onTap: _balik,
                      child: AnimatedBuilder(
                        animation: _flip,
                        builder: (context, _) {
                          final sudut = _flip.value * pi;
                          final sisiBelakang = _flip.value >= 0.5;
                          final isiKartu = Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: tema.lembut,
                                width: 4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: tema.lembut,
                                  offset: const Offset(0, 8),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    sisiBelakang ? 'Cara baca' : 'Aksara',
                                    style: GoogleFonts.baloo2(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Expanded(
                                    child: Center(
                                      child: Text(
                                        sisiBelakang
                                            ? (_kartuAktif['belakang']
                                                      as String? ??
                                                  '')
                                            : (_kartuAktif['depan']
                                                      as String? ??
                                                  ''),
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.baloo2(
                                          fontSize: sisiBelakang ? 46 : 80,
                                          fontWeight: FontWeight.w800,
                                          color: tema.gelap,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'Ketuk kartu untuk membalik',
                                    style: GoogleFonts.baloo2(
                                      fontSize: 12.5,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );

                          return Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.0012)
                              ..rotateY(sudut),
                            child: sisiBelakang
                                ? Transform(
                                    alignment: Alignment.center,
                                    transform: Matrix4.identity()
                                      ..rotateY(pi),
                                    child: isiKartu,
                                  )
                                : isiKartu,
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _tombol(
                        ikon: Icons.arrow_back_rounded,
                        label: 'Sebelumnya',
                        aktif: _pos > 0,
                        onTap: () => _pindah(-1),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _balik,
                          icon: const Icon(Icons.flip_rounded, size: 20),
                          label: const Text('Balik'),
                          style: FilledButton.styleFrom(
                            backgroundColor: tema.utama,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _tombol(
                        ikon: Icons.arrow_forward_rounded,
                        label: 'Berikutnya',
                        aktif: _pos < _urutan.length - 1,
                        onTap: () => _pindah(1),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _tombol({
    required IconData ikon,
    required String label,
    required bool aktif,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: label,
      child: SizedBox(
        width: 54,
        height: 50,
        child: OutlinedButton(
          onPressed: aktif ? onTap : null,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            side: const BorderSide(color: Color(0xFFFFE3A3), width: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: Icon(ikon, color: _kBrown, size: 22),
        ),
      ),
    );
  }
}
