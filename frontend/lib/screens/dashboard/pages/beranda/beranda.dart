import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import '../profil/profil.dart';

// Beranda
class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key});

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  Map<String, dynamic>? _profil;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await JafunApi.profil();
      if (mounted) setState(() => _profil = data);
    } on ApiException {
      // Tampilkan data sesi terakhir sebagai fallback.
    }
  }

  String get _nama =>
      (_profil?['nama'] as String?) ??
      (ApiClient.user?['nama'] as String?) ??
      'Siswa';

  int get _level => (_profil?['level'] as int?) ?? 1;
  int get _poin => (_profil?['totalPoin'] as int?) ?? 0;
  int get _kehadiran => (_profil?['kehadiran'] as int?) ?? 0;
  String get _label =>
      (_profil?['levelLabel'] as String?) ?? 'Butuh Bimbingan';
  int get _sisaPoin => (_profil?['poinSampaiLevelBerikutnya'] as int?) ?? 400;

  double get _progressLevel =>
      ((400 - _sisaPoin).clamp(0, 400)) / 400.0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 16),
              _buildGreetingCard(),
              const SizedBox(height: 18),
              _buildStatusBelajar(),
              const SizedBox(height: 18),
              _buildMisiHarian(),
              const SizedBox(height: 22),
              _buildPetualanganBelajar(),
              const SizedBox(height: 22),
              _buildJoinKelas(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // Header
  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 20,
              backgroundColor: Color(0xFFFFB400),
              child: Icon(Icons.pets_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 10),
            Text(
              'JaFun',
              style: GoogleFonts.baloo2(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFE08A00),
              ),
            ),
          ],
        ),
        Row(
          children: [
            _buildPill('Lv. $_level', const Color(0xFFE3F2FD), const Color(0xFF1E78D0), Icons.star_rounded),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ProfilPage()),
                );
                _load();
              },
              child: const CircleAvatar(
                radius: 18,
                backgroundColor: Color(0xFFFF8B73),
                child: Icon(Icons.person, color: Colors.white),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Greeting Card
  Widget _buildGreetingCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFD36B), Color(0xFFFFA94D)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0xFFC98A00), offset: Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Halo, $_nama!',
                style: GoogleFonts.baloo2(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              _buildPill('$_kehadiran Hari', Colors.white, const Color(0xFFE08A00), Icons.local_fire_department_rounded),
            ],
          ),
          Text(
            'Semangat sambut aksara di kelasmu!',
            style: GoogleFonts.baloo2(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
          ),
          const SizedBox(height: 14),

          // Bubble chat maskot
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const CircleAvatar(
                radius: 26,
                backgroundColor: Colors.white,
                child: Icon(Icons.pets_rounded, color: Color(0xFFFFB400), size: 30),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Semangat belajar! Kamu punya $_poin poin. Kurang $_sisaPoin poin lagi untuk naik ke Level ${_level + 1}.',
                    style: GoogleFonts.baloo2(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      color: const Color(0xFF5A4A3A),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Status Belajar
  Widget _buildStatusBelajar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFBFE8C4), width: 3),
        boxShadow: const [BoxShadow(color: Color(0xFFBFE8C4), offset: Offset(0, 5))],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 28,
            backgroundColor: Color(0xFFE6F7E8),
            child: Icon(Icons.psychology_rounded, color: Color(0xFF3FA34D), size: 34),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Status Belajarmu',
                  style: GoogleFonts.baloo2(fontSize: 14, height: 1.0, color: Colors.grey.shade600),
                ),
                Text(
                  _label.toUpperCase(),
                  style: GoogleFonts.baloo2(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: const Color(0xFF3FA34D),
                  ),
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: _progressLevel,
                  minHeight: 12,
                  backgroundColor: const Color(0xFFD9F2DC),
                  color: const Color(0xFF6BCB77),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${(_progressLevel * 100).round()}%',
            style: GoogleFonts.baloo2(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF3FA34D),
            ),
          ),
        ],
      ),
    );
  }

  // Misi Harian
  Widget _buildMisiHarian() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFE3A3), width: 3),
        boxShadow: const [BoxShadow(color: Color(0xFFFFE3A3), offset: Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.checklist_rounded, color: Color(0xFFE08A00), size: 26),
                  const SizedBox(width: 6),
                  Text(
                    'Misi Harian',
                    style: GoogleFonts.baloo2(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF5A4A3A),
                    ),
                  ),
                ],
              ),
              _buildPill('1/3 Selesai', const Color(0xFFFFF3D6), const Color(0xFFE08A00), null),
            ],
          ),
          const SizedBox(height: 8),
          _buildTaskItem(Icons.style_rounded, 'Selesaikan 1 Uji Flashcard', '+20', true),
          _buildTaskItem(Icons.sports_esports_rounded, 'Main Ketapel Aksara 1x', '+15', false),
          _buildTaskItem(Icons.edit_rounded, 'Tulis Aksara hari ini', '+15', false),
        ],
      ),
    );
  }

  Widget _buildTaskItem(IconData icon, String title, String points, bool isDone) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDone ? const Color(0xFFE6F7E8) : const Color(0xFFFFF8E8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(icon, size: 28, color: isDone ? const Color(0xFF3FA34D) : const Color(0xFFE08A00)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.baloo2(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.1,
                decoration: isDone ? TextDecoration.lineThrough : null,
                color: isDone ? Colors.grey : const Color(0xFF5A4A3A),
              ),
            ),
          ),
          Text(
            points,
            style: GoogleFonts.baloo2(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: isDone ? const Color(0xFF3FA34D) : const Color(0xFFE08A00),
            ),
          ),
          const Icon(Icons.star_rounded, size: 18, color: Color(0xFFFFB400)),
          const SizedBox(width: 6),
          Icon(
            isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            color: isDone ? const Color(0xFF6BCB77) : Colors.grey.shade400,
            size: 28,
          ),
        ],
      ),
    );
  }

  // Petualangan Belajar
  Widget _buildPetualanganBelajar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Petualangan Belajar',
          style: GoogleFonts.baloo2(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF5A4A3A),
          ),
        ),
        const SizedBox(height: 10),
        _buildAdventureCard(
          title: 'Kartu Aksara',
          desc: '20 Aksara Carakan Dasar',
          color: const Color(0xFFFFE9C2),
          tile: Text('ꦲ', style: GoogleFonts.notoSansJavanese(fontSize: 34, color: Colors.white)),
          tileColor: const Color(0xFFFF8B73),
          btnText: 'Buka',
          btnColor: const Color(0xFFFFB400),
        ),
        const SizedBox(height: 14),
        _buildAdventureCard(
          title: 'Minigame Ceria',
          desc: 'Block Blast, Ketapel & Tulis Aksara',
          color: const Color(0xFFD9ECFF),
          tile: const Icon(Icons.sports_esports_rounded, color: Colors.white, size: 38),
          tileColor: const Color(0xFF5AA9F0),
          btnText: 'Main',
          btnColor: const Color(0xFFFF8B73),
        ),
      ],
    );
  }

  Widget _buildAdventureCard({
    required String title,
    required String desc,
    required Color color,
    required Widget tile,
    required Color tileColor,
    required String btnText,
    required Color btnColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tileColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: tile,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.baloo2(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: const Color(0xFF5A4A3A),
                  ),
                ),
                Text(
                  desc,
                  style: GoogleFonts.baloo2(fontSize: 13, height: 1.2, color: Colors.black54),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: btnColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: Text(btnText, style: GoogleFonts.baloo2(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  // Gabung Kelas
  Widget _buildJoinKelas() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFCF8A), width: 3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.school_rounded, color: Color(0xFF5AA9F0), size: 24),
              const SizedBox(width: 6),
              Text(
                'Belum gabung kelas guru?',
                style: GoogleFonts.baloo2(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF5A4A3A),
                ),
              ),
            ],
          ),
          Text(
            'Masukkan kode 6 digit dari gurumu untuk membuka taman minigame dan tugas sekolah!',
            style: GoogleFonts.baloo2(fontSize: 14, height: 1.2, color: Colors.black54),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Contoh: AKS45T',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: const BorderSide(color: Color(0xFFFFD966), width: 2.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6BCB77),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                child: Text('Gabung', style: GoogleFonts.baloo2(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Label kecil pill
  Widget _buildPill(String text, Color bg, Color fg, IconData? icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) Icon(icon, size: 16, color: fg),
          if (icon != null) const SizedBox(width: 4),
          Text(
            text,
            style: GoogleFonts.baloo2(fontSize: 14, fontWeight: FontWeight.w800, color: fg),
          ),
        ],
      ),
    );
  }
}