import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/google_auth.dart';
import '../../../../services/jafun_api.dart';
import '../../../welcome/welcome.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  Map<String, dynamic>? _profil;
  List<dynamic> _lencana = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([JafunApi.profil(), JafunApi.lencana()]);
      if (!mounted) return;
      setState(() {
        _profil = (results[0] as Map).cast<String, dynamic>();
        _lencana = results[1] as List<dynamic>;
        _loading = false;
      });
    } on ApiException {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _nama =>
      (_profil?['nama'] as String?) ??
      (ApiClient.user?['nama'] as String?) ??
      'Siswa';
  int get _level => (_profil?['level'] as int?) ?? 1;
  int get _poin => (_profil?['totalPoin'] as int?) ?? 0;
  int get _kehadiran => (_profil?['kehadiran'] as int?) ?? 0;
  String get _kelas =>
      (_profil?['kelas'] as String?) ??
      (ApiClient.user?['kelas'] as String?) ??
      '-';
  String get _sekolah =>
      (_profil?['sekolah'] as String?) ??
      (ApiClient.user?['sekolah'] as String?) ??
      'JaFun';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
        child: Stack(
          children: [
            Positioned(top: -40, left: -40, child: _buildBubble(140, const Color(0xFFFFD966))),
            Positioned(top: 200, right: -40, child: _buildBubble(100, const Color(0xFFFFB5A0))),
            Positioned(bottom: 80, left: -30, child: _buildBubble(90, const Color(0xFFC8F0C0))),
            SafeArea(
              child: RefreshIndicator(
                onRefresh: _load,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: 18),
                      _buildProfileCard(),
                      const SizedBox(height: 24),
                      Text(
                        'Lencana Prestasi',
                        style: GoogleFonts.baloo2(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF5A4A3A),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_loading)
                        const Center(child: CircularProgressIndicator())
                      else if (_lencana.isEmpty)
                        Text(
                          'Belum ada lencana.',
                          style: GoogleFonts.baloo2(color: Colors.black54),
                        )
                      else
                        ..._lencana.map((item) {
                          final badge = (item as Map).cast<String, dynamic>();
                          return _buildBadgeCard(
                            icon: _ikonBadge(badge['ikon'] as String?),
                            title: (badge['judul'] as String?) ?? 'Lencana',
                            desc: (badge['deskripsi'] as String?) ?? '',
                            color: _warnaBadge(badge['warna'] as String?),
                            soft: _warnaBadge(badge['warna'] as String?, alpha: 0.18),
                            dimiliki: (badge['dimiliki'] as bool?) ?? false,
                          );
                        }),
                      const SizedBox(height: 8),
                      _buildLogoutButton(context),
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

  IconData _ikonBadge(String? kode) {
    switch (kode) {
      case 'school_rounded':
        return Icons.school_rounded;
      case 'whatshot_rounded':
        return Icons.whatshot_rounded;
      case 'star_rounded':
        return Icons.star_rounded;
      default:
        return Icons.emoji_events_rounded;
    }
  }

  Color _warnaBadge(String? hex, {double alpha = 1}) {
    var value = hex?.replaceFirst('#', '') ?? '6BCB77';
    if (value.length == 6) value = 'FF$value';
    final parsed = int.tryParse(value, radix: 16) ?? 0xFF6BCB77;
    return Color(parsed).withValues(alpha: alpha);
  }

  Widget _buildBubble(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.4), shape: BoxShape.circle),
    );
  }

  // Header
  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFE08A00), size: 28),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Profil Siswa',
                style: GoogleFonts.baloo2(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFFE08A00),
                ),
              ),
              Text(
                'Lihat perkembangan belajarmu.',
                style: GoogleFonts.baloo2(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF5A4A3A),
                ),
              ),
            ],
          ),
        ),
        const CircleAvatar(
          radius: 24,
          backgroundColor: Color(0xFFFFB400),
          child: Icon(Icons.settings_rounded, color: Colors.white, size: 26),
        ),
      ],
    );
  }

  // Kartu Profil
  Widget _buildProfileCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFE3A3), width: 3),
        boxShadow: const [BoxShadow(color: Color(0xFFFFE3A3), offset: Offset(0, 5))],
      ),
      child: Column(
        children: [
          // Foto Profil dan Label di Stack
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              const CircleAvatar(
                radius: 48,
                backgroundColor: Color(0xFFFFF3D6),
                child: Icon(Icons.face_rounded, size: 56, color: Color(0xFFE08A00)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE08A00),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Lv. $_level',
                  style: GoogleFonts.baloo2(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _nama,
            style: GoogleFonts.baloo2(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF5A4A3A),
            ),
          ),
          Text(
            '$_kelas - $_sekolah',
            style: GoogleFonts.baloo2(fontSize: 14, color: Colors.black54),
          ),
          const SizedBox(height: 16),

          // Statistik
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStatItem(Icons.stars_rounded, const Color(0xFFFFB400), '$_poin', 'Total Poin'),
              _buildStatItem(Icons.local_fire_department_rounded, const Color(0xFFFF8B73), '$_kehadiran Hari', 'Kehadiran'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, Color color, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        Text(
          value,
          style: GoogleFonts.baloo2(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF5A4A3A),
          ),
        ),
        Text(label, style: GoogleFonts.baloo2(fontSize: 13, color: Colors.black54)),
      ],
    );
  }

  // Kartu Lencana
  Widget _buildBadgeCard({
    required IconData icon,
    required String title,
    required String desc,
    required Color color,
    required Color soft,
    bool dimiliki = true,
  }) {
    return Opacity(
      opacity: dimiliki ? 1 : 0.55,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: soft, width: 3),
          boxShadow: [BoxShadow(color: soft, offset: const Offset(0, 5))],
        ),
        child: Row(
          children: [
            // ikon lencana
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, size: 32, color: Colors.white),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.baloo2(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                      color: const Color(0xFF5A4A3A),
                    ),
                  ),
                  Text(
                    desc,
                    style: GoogleFonts.baloo2(fontSize: 13, color: Colors.black54),
                  ),
                ],
              ),
            ),
            Icon(
              dimiliki ? Icons.verified_rounded : Icons.lock_outline_rounded,
              color: dimiliki ? const Color(0xFF6BCB77) : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  // Keluar
  Widget _buildLogoutButton(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFFF8B73),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      onPressed: () => _showLogoutDialog(context),
      icon: const Icon(Icons.logout_rounded),
      label: Text(
        'Keluar Akun',
        style: GoogleFonts.baloo2(fontSize: 15, fontWeight: FontWeight.w800),
      ),
    );
  }

  // Dialog konfirmasi
  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Keluar Akun',
            style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
          ),
          content: const Text('Apakah kamu yakin ingin keluar?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context); // tutup dialog
                await ApiClient.clearSession();
                await googleAuthBawaan.keluar();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                  (route) => false,
                );
              },
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }
}