import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import 'tebakhewan.dart';
import 'blockblast.dart';
import 'tulisaksara.dart';

class MinigamePage extends StatefulWidget {
  const MinigamePage({super.key});

  @override
  State<MinigamePage> createState() => _MinigamePageState();
}

class _MinigamePageState extends State<MinigamePage> {
  int _poin = (ApiClient.user?['totalPoin'] as int?) ?? 0;

  @override
  void initState() {
    super.initState();
    _loadPoin();
  }

  Future<void> _loadPoin() async {
    try {
      final data = await JafunApi.profil();
      if (!mounted) return;
      setState(() => _poin = (data['totalPoin'] as int?) ?? _poin);
    } on ApiException {
      // Pakai poin sesi terakhir sebagai fallback.
    }
  }

  Future<void> _buka(Widget halaman) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => halaman),
    );
    _loadPoin();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      // SingleChildScrollView agar halaman bisa di-scroll (Modul 4.4.5)
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 18),
            _buildEventBanner(),
            const SizedBox(height: 24),

            Text(
              'Pilih Permainan',
              style: GoogleFonts.baloo2(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF5A4A3A),
              ),
            ),
            const SizedBox(height: 12),

            // GRID MINIGAME: 2 kolom
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true, // agar bisa dipakai di dalam SingleChildScrollView
              physics: const NeverScrollableScrollPhysics(), // scroll diserahkan ke parent
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 0.8,
              padding: const EdgeInsets.only(bottom: 8), // ruang untuk bayangan baris terakhir
              children: [
                _buildGameCard(
                  title: 'Block Blast',
                  desc: 'Susun balok & kuis aksara',
                  icon: Icons.extension_rounded,
                  color: const Color(0xFFFFC53D),
                  shadowColor: const Color(0xFFD19A00),
                  tag: 'Timer',
                  tagIcon: Icons.timer_outlined,
                  onTap: () => _buka(const BlockBlastPage()),
                ),
                _buildGameCard(
                  title: 'Tebak Hewan',
                  desc: 'Susun huruf nama hewan',
                  icon: Icons.pets_rounded,
                  color: const Color(0xFF6BCB77),
                  shadowColor: const Color(0xFF3F9952),
                  tag: 'Sentuh & Geser',
                  tagIcon: Icons.touch_app_outlined,
                  onTap: () => _buka(const TebakHewanPage()),
                ),
                _buildGameCard(
                  title: 'Tulis Aksara',
                  desc: 'Latihan menulis aksara',
                  icon: Icons.edit_rounded,
                  color: const Color(0xFF5AA9F0),
                  shadowColor: const Color(0xFF2B75B8),
                  tag: 'Menulis',
                  tagIcon: Icons.draw_outlined,
                  onTap: () => _buka(const TulisAksaraPage()),
                ),
                _buildGameCard(
                  title: 'Segera Hadir',
                  desc: 'Permainan baru berikutnya',
                  icon: Icons.lock_outline_rounded,
                  color: Colors.grey.shade300,
                  shadowColor: Colors.grey.shade400,
                  tag: 'Terkunci',
                  tagIcon: Icons.hourglass_empty_rounded,
                  isLocked: true,
                  onTap: () {},
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 1. HEADER: judul + jumlah poin
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Taman Bermain',
                style: GoogleFonts.baloo2(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFFE08A00),
                ),
              ),
              Text(
                'Bermain sambil mengasah ingatan aksara.',
                style: GoogleFonts.baloo2(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF5A4A3A),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Indikator poin
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFD966), width: 2.5),
          ),
          child: Row(
            children: [
              const Icon(Icons.stars_rounded, color: Color(0xFFFFB400), size: 22),
              const SizedBox(width: 4),
              Text(
                '$_poin',
                style: GoogleFonts.baloo2(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFFE08A00),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 2. BANNER TANTANGAN HARI INI
  Widget _buildEventBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF8B73), Color(0xFFFFB07A)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0xFFD1604A), offset: Offset(0, 6))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.bolt_rounded, size: 18, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      'Tantangan Hari Ini',
                      style: GoogleFonts.baloo2(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Selesaikan Block Blast 3 kali untuk mendapat bonus 50 poin!',
                  style: GoogleFonts.baloo2(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                // Progress tantangan (0 dari 3)
                Row(
                  children: [
                    const Expanded(
                      child: LinearProgressIndicator(
                        value: 0.0,
                        minHeight: 10,
                        backgroundColor: Color(0x55FFFFFF),
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '0/3',
                      style: GoogleFonts.baloo2(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 54),
        ],
      ),
    );
  }

  // 3. KARTU GAME (dipakai berulang untuk tiap permainan)
  Widget _buildGameCard({
    required String title,
    required String desc,
    required IconData icon,
    required Color color,
    required Color shadowColor,
    required String tag,
    required IconData tagIcon,
    required VoidCallback onTap,
    bool isLocked = false,
  }) {
    return GestureDetector(
      onTap: isLocked ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.7), width: 3),
          // Bayangan tebal di bawah = efek 3D
          boxShadow: [BoxShadow(color: shadowColor, offset: const Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Ikon
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.35),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, size: 32, color: isLocked ? Colors.grey.shade500 : Colors.white),
            ),

            // Judul & deskripsi
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.baloo2(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                    color: isLocked ? Colors.grey.shade600 : Colors.white,
                  ),
                ),
                Text(
                  desc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.baloo2(
                    fontSize: 12,
                    height: 1.1,
                    color: isLocked ? Colors.grey.shade600 : Colors.white,
                  ),
                ),
              ],
            ),

            // Tag kecil
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(tagIcon, size: 13, color: isLocked ? Colors.grey : shadowColor),
                  const SizedBox(width: 4),
                  Text(
                    tag,
                    style: GoogleFonts.baloo2(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: isLocked ? Colors.grey : shadowColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}