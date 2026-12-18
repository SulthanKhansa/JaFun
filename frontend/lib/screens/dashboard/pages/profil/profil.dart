import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/google_auth.dart';
import '../../../../services/jafun_api.dart';
import '../../../welcome/welcome.dart';
import 'edit_profil.dart';
import 'panduan.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kCoral = Color(0xFFFF8B73);
const _kCoralDark = Color(0xFFD1604A);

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
      final results = await Future.wait([
        JafunApi.profil(),
        JafunApi.lencana(),
      ]);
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
  String get _email =>
      (_profil?['email'] as String?) ??
      (ApiClient.user?['email'] as String?) ??
      '';
  String get _sekolah =>
      (_profil?['sekolah'] as String?)?.trim() ??
      (ApiClient.user?['sekolah'] as String?)?.trim() ??
      '';
  int get _jumlahLencana => _lencana.where((item) {
    final badge = (item as Map).cast<String, dynamic>();
    return (badge['dimiliki'] as bool?) ?? false;
  }).length;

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
            Positioned(
              top: -40,
              left: -40,
              child: _buildBubble(140, const Color(0xFFFFD966)),
            ),
            Positioned(
              top: 200,
              right: -40,
              child: _buildBubble(100, const Color(0xFFFFB5A0)),
            ),
            Positioned(
              bottom: 80,
              left: -30,
              child: _buildBubble(90, const Color(0xFFC8F0C0)),
            ),
            SafeArea(
              child: RefreshIndicator(
                onRefresh: _load,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: 18),
                      _buildProfileCard(),
                      const SizedBox(height: 22),
                      _buildPengaturanCard(context),
                      const SizedBox(height: 24),
                      Text(
                        'Lencana Prestasi',
                        style: GoogleFonts.baloo2(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _kBrown,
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
                            soft: _warnaBadge(
                              badge['warna'] as String?,
                              alpha: 0.18,
                            ),
                            dimiliki: (badge['dimiliki'] as bool?) ?? false,
                          );
                        }),
                      const SizedBox(height: 12),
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
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.4),
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _buildBulatIcon({
    required IconData icon,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFFFE3A3), width: 2.5),
          ),
          child: Icon(icon, color: _kOrange, size: 24, semanticLabel: tooltip),
        ),
      ),
    );
  }

  // Header
  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        _buildBulatIcon(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Kembali',
          onTap: () => Navigator.pop(context),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Profil Saya',
                style: GoogleFonts.baloo2(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  color: _kOrange,
                ),
              ),
              Text(
                'Lihat perkembangan belajarmu.',
                style: GoogleFonts.baloo2(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _kBrown,
                ),
              ),
            ],
          ),
        ),
        _buildBulatIcon(
          icon: Icons.settings_rounded,
          tooltip: 'Pengaturan',
          onTap: () => _bukaPengaturan(context),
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
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFFFE3A3), width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0xFFFFE3A3), offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFFFF3D6),
                    ),
                    child: const CircleAvatar(
                      radius: 38,
                      backgroundColor: Color(0xFFFFE3A3),
                      child: Icon(
                        Icons.face_rounded,
                        size: 46,
                        color: _kOrange,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -4,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _kOrange,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Text(
                        'Lv. $_level',
                        style: GoogleFonts.baloo2(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _nama,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.baloo2(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        color: _kBrown,
                      ),
                    ),
                    if (_email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        _email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.baloo2(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF5FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.school_rounded,
                            size: 15,
                            color: Color(0xFF1E78D0),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              _sekolah.isEmpty
                                  ? 'Sekolah belum diisi'
                                  : _sekolah,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.baloo2(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1E78D0),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(height: 2, color: const Color(0xFFFFF0CF)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  Icons.stars_rounded,
                  const Color(0xFFFFB400),
                  '$_poin',
                  'Total Poin',
                ),
              ),
              Container(width: 2, height: 46, color: const Color(0xFFFFF0CF)),
              Expanded(
                child: _buildStatItem(
                  Icons.local_fire_department_rounded,
                  _kCoral,
                  '$_kehadiran Hari',
                  'Kehadiran',
                ),
              ),
              Container(width: 2, height: 46, color: const Color(0xFFFFF0CF)),
              Expanded(
                child: _buildStatItem(
                  Icons.emoji_events_rounded,
                  const Color(0xFF6BCB77),
                  '$_jumlahLencana',
                  'Lencana',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    IconData icon,
    Color color,
    String value,
    String label,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 26),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.baloo2(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: _kBrown,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.baloo2(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _buildPengaturanCard(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFE3A3), width: 3),
      ),
      child: Column(
        children: [
          _buildMenuTile(
            icon: Icons.edit_rounded,
            title: 'Edit Profil',
            subtitle: 'Ubah nama, sekolah, dan NISN',
            onTap: () => _bukaEditProfil(context),
          ),
          const Divider(height: 1, indent: 62, endIndent: 16),
          _buildMenuTile(
            icon: Icons.menu_book_rounded,
            title: 'Panduan',
            subtitle: 'Cara belajar dan memakai JaFun',
            onTap: () => _bukaPanduan(context),
          ),
          const Divider(height: 1, indent: 62, endIndent: 16),
          _buildMenuTile(
            icon: Icons.info_rounded,
            title: 'Tentang JaFun',
            subtitle: 'Informasi aplikasi',
            onTap: () => _bukaTentang(),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3D6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: _kOrange, size: 21),
      ),
      title: Text(
        title,
        style: GoogleFonts.baloo2(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: _kBrown,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.baloo2(fontSize: 12, color: Colors.black54),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: Color(0xFFB9A88F),
      ),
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
                      color: _kBrown,
                    ),
                  ),
                  Text(
                    desc,
                    style: GoogleFonts.baloo2(
                      fontSize: 13,
                      color: Colors.black54,
                    ),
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
    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0xFFFFD0C4), offset: Offset(0, 4)),
        ],
      ),
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: _kCoralDark,
          side: const BorderSide(color: _kCoral, width: 2.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        onPressed: () => _showLogoutDialog(context),
        icon: const Icon(Icons.logout_rounded, size: 22),
        label: Text(
          'Keluar Akun',
          style: GoogleFonts.baloo2(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  void _bukaPengaturan(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: const BoxDecoration(
            color: Color(0xFFFFFBF2),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0D5C2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Pengaturan',
                    style: GoogleFonts.baloo2(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _kBrown,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _buildSheetTile(
                  icon: Icons.edit_rounded,
                  title: 'Edit Profil',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _bukaEditProfil(context);
                  },
                ),
                _buildSheetTile(
                  icon: Icons.menu_book_rounded,
                  title: 'Panduan',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _bukaPanduan(context);
                  },
                ),
                _buildSheetTile(
                  icon: Icons.info_rounded,
                  title: 'Tentang JaFun',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _bukaTentang();
                  },
                ),
                _buildSheetTile(
                  icon: Icons.logout_rounded,
                  title: 'Keluar Akun',
                  warna: _kCoralDark,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showLogoutDialog(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSheetTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color warna = _kOrange,
  }) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: warna.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: warna, size: 22),
      ),
      title: Text(
        title,
        style: GoogleFonts.baloo2(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: _kBrown,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: Color(0xFFB9A88F),
      ),
    );
  }

  Future<void> _bukaEditProfil(BuildContext context) async {
    final hasil = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            EditProfilScreen(profil: _profil ?? ApiClient.user ?? {}),
      ),
    );
    if (hasil == null || !mounted) return;
    setState(() => _profil = {...?_profil, ...hasil});
    await _load();
  }

  void _bukaPanduan(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PanduanScreen()),
    );
  }

  void _bukaTentang() {
    showAboutDialog(
      context: context,
      applicationName: 'JaFun',
      applicationVersion: '1.0.0',
      applicationIcon: const CircleAvatar(
        backgroundColor: Color(0xFFFFB400),
        child: Icon(Icons.pets_rounded, color: Colors.white),
      ),
      children: const [
        Text(
          'JaFun adalah aplikasi belajar aksara Jawa yang seru untuk siswa. '
          'Belajar lewat materi, flashcard, kuis, dan minigame.',
        ),
      ],
    );
  }

  // Dialog konfirmasi
  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            'Keluar Akun',
            style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
          ),
          content: const Text('Apakah kamu yakin ingin keluar?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Batal',
                style: GoogleFonts.baloo2(
                  fontWeight: FontWeight.w700,
                  color: _kBrown,
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext); // tutup dialog
                await ApiClient.clearSession();
                await googleAuthBawaan.keluar();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const WelcomeScreen(),
                  ),
                  (route) => false,
                );
              },
              child: Text(
                'Keluar',
                style: GoogleFonts.baloo2(
                  fontWeight: FontWeight.w800,
                  color: _kCoralDark,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
