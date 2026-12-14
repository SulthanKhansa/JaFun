import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import 'blockblast.dart';
import 'game_data.dart';
import 'ketapel.dart';
import 'tulisaksara.dart';

class _InfoGame {
  const _InfoGame({
    required this.nama,
    required this.deskripsi,
    required this.tag,
    required this.ikon,
    required this.tagIkon,
    required this.warna,
    required this.bayangan,
    required this.buat,
  });

  final String nama;
  final String deskripsi;
  final String tag;
  final IconData ikon;
  final IconData tagIkon;
  final Color warna;
  final Color bayangan;
  final Widget Function(SetGame set) buat;
}

final List<_InfoGame> _daftarGame = [
  _InfoGame(
    nama: 'Block Blast',
    deskripsi: 'Susun balok & kuis aksara',
    tag: 'Timer',
    ikon: Icons.extension_rounded,
    tagIkon: Icons.timer_outlined,
    warna: const Color(0xFFFFC53D),
    bayangan: const Color(0xFFD19A00),
    buat: (set) => BlockBlastPage(set: set),
  ),
  _InfoGame(
    nama: 'Ketapel Aksara',
    deskripsi: 'Tembak jawaban yang benar',
    tag: 'Jawaban Bergerak',
    ikon: Icons.gps_fixed_rounded,
    tagIkon: Icons.open_with_rounded,
    warna: const Color(0xFF6BCB77),
    bayangan: const Color(0xFF3F9952),
    buat: (set) => KetapelPage(set: set),
  ),
  _InfoGame(
    nama: 'Tulis Aksara',
    deskripsi: 'Tulis atau scan tulisanmu',
    tag: 'Menulis',
    ikon: Icons.edit_rounded,
    tagIkon: Icons.draw_outlined,
    warna: const Color(0xFF5AA9F0),
    bayangan: const Color(0xFF2B75B8),
    buat: (set) => TulisAksaraPage(set: set),
  ),
];

class MinigamePage extends StatefulWidget {
  const MinigamePage({super.key});

  @override
  State<MinigamePage> createState() => _MinigamePageState();
}

class _MinigamePageState extends State<MinigamePage> {
  int _poin = (ApiClient.user?['totalPoin'] as int?) ?? 0;
  List<Map<String, dynamic>> _sets = [];
  bool _memuatSet = true;
  bool _sedangMemuat = false;

  @override
  void initState() {
    super.initState();
    _loadPoin();
    _loadSet();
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

  Future<void> _loadSet() async {
    try {
      final data = await JafunApi.flashcardSets();
      if (!mounted) return;
      setState(() {
        _sets = data
            .map((item) => (item as Map).cast<String, dynamic>())
            .toList();
        _memuatSet = false;
      });
    } on ApiException {
      if (!mounted) return;
      setState(() => _memuatSet = false);
    }
  }

  // Tantangan berganti otomatis setiap hari.
  int get _hari => DateTime.now().difference(DateTime(2026, 1, 1)).inDays;

  _InfoGame get _gameHarian => _daftarGame[_hari % _daftarGame.length];

  Map<String, dynamic>? get _setHarian =>
      _sets.isEmpty ? null : _sets[_hari % _sets.length];

  Future<void> _buka(Widget halaman) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => halaman),
    );
    _loadPoin();
  }

  Future<void> _mulai(_InfoGame info) async {
    if (_sedangMemuat) return;
    if (_sets.isEmpty) {
      _pesan('Belum ada set flashcard. Buat dulu di menu Belajar.');
      return;
    }
    final set = await pilihSetGame(context, namaGame: info.nama);
    if (set == null || !mounted) return;
    await _buka(info.buat(set));
  }

  Future<void> _mainkanHarian() async {
    if (_sedangMemuat) return;
    final info = _gameHarian;
    final setInfo = _setHarian;
    if (setInfo == null) {
      _pesan('Belum ada set flashcard. Buat dulu di menu Belajar.');
      return;
    }

    setState(() => _sedangMemuat = true);
    SetGame? set;
    try {
      final detail = await JafunApi.flashcardSetDetail(setInfo['id'] as String);
      set = SetGame.dariDetail(detail);
    } on ApiException catch (error) {
      _pesan(error.message);
    } finally {
      if (mounted) setState(() => _sedangMemuat = false);
    }
    if (!mounted || set == null) return;
    await _buka(info.buat(set));
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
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
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 0.8,
              padding: const EdgeInsets.only(bottom: 8),
              children: [
                ..._daftarGame.map(
                  (info) => _buildGameCard(
                    title: info.nama,
                    desc: info.deskripsi,
                    icon: info.ikon,
                    color: info.warna,
                    shadowColor: info.bayangan,
                    tag: info.tag,
                    tagIcon: info.tagIkon,
                    onTap: () => _mulai(info),
                  ),
                ),
                _buildGameCard(
                  title: 'Segera Hadir',
                  desc: 'Permainan baru sedang disiapkan',
                  icon: Icons.auto_awesome_rounded,
                  color: const Color(0xFFB388EB),
                  shadowColor: const Color(0xFF8B5FC7),
                  tag: 'Coming soon',
                  tagIcon: Icons.hourglass_top_rounded,
                  onTap: () {},
                  aktif: false,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFD966), width: 2.5),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.stars_rounded,
                color: Color(0xFFFFB400),
                size: 22,
              ),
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

  Widget _buildEventBanner() {
    final set = _setHarian;
    final teks = _memuatSet
        ? 'Menyiapkan tantangan...'
        : set == null
        ? 'Belum ada set flashcard. Buat set dulu di menu Belajar.'
        : 'Main ${_gameHarian.nama} dengan set "${set['judul']}"';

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
        boxShadow: const [
          BoxShadow(color: Color(0xFFD1604A), offset: Offset(0, 6)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.bolt_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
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
                const SizedBox(height: 2),
                Text(
                  teks,
                  style: GoogleFonts.baloo2(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    SizedBox(
                      height: 36,
                      child: ElevatedButton.icon(
                        onPressed: set == null || _sedangMemuat
                            ? null
                            : _mainkanHarian,
                        icon: _sedangMemuat
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Color(0xFFE08A00),
                                ),
                              )
                            : const Icon(Icons.play_arrow_rounded, size: 20),
                        label: Text(
                          'Main',
                          style: GoogleFonts.baloo2(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFFD1604A),
                          disabledBackgroundColor: Colors.white.withOpacity(
                            0.6,
                          ),
                          disabledForegroundColor: Colors.grey,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Berganti setiap hari',
                        style: GoogleFonts.baloo2(
                          fontSize: 11,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 48),
        ],
      ),
    );
  }

  Widget _buildGameCard({
    required String title,
    required String desc,
    required IconData icon,
    required Color color,
    required Color shadowColor,
    required String tag,
    required IconData tagIcon,
    required VoidCallback onTap,
    bool aktif = true,
  }) {
    return GestureDetector(
      onTap: aktif ? onTap : null,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: aktif ? color : color.withOpacity(0.75),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.7), width: 3),
          boxShadow: [
            BoxShadow(
              color: aktif ? shadowColor : shadowColor.withOpacity(0.5),
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.35),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, size: 32, color: Colors.white),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.baloo2(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                    color: Colors.white,
                  ),
                ),
                Text(
                  desc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.baloo2(
                    fontSize: 12,
                    height: 1.1,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(tagIcon, size: 13, color: shadowColor),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      tag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.baloo2(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: shadowColor,
                      ),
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
