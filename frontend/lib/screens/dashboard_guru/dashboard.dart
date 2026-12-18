import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../welcome/welcome.dart';
import '../../services/api_client.dart';
import '../../services/google_auth.dart';
import '../../services/jafun_api.dart';
import 'kelas_konten.dart';
import 'smartboard.dart';

// Palet warna (sama dengan halaman siswa)
const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kGreen = Color(0xFF6BCB77);
const _kGreenDark = Color(0xFF3FA34D);
const _kBlue = Color(0xFF5AA9F0);
const _kBlueDark = Color(0xFF2B75B8);
const _kRed = Color(0xFFFF8B73);

class DashboardGuru extends StatefulWidget {
  const DashboardGuru({super.key});

  @override
  State<DashboardGuru> createState() => _DashboardGuruState();
}

class _DashboardGuruState extends State<DashboardGuru> {
  Map<String, dynamic>? _ringkasan;
  List<Map<String, dynamic>> _siswa = const [];
  List<Map<String, dynamic>> _kelas = const [];
  List<Map<String, dynamic>> _kelasSaya = const [];
  bool _loading = true;
  bool _membuatKelas = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hasil = await Future.wait([
        JafunApi.guruRingkasan(),
        JafunApi.guruSiswa(),
        JafunApi.guruKelas(),
        JafunApi.guruKelasSaya(),
      ]);
      if (!mounted) return;
      setState(() {
        _ringkasan = (hasil[0] as Map).cast<String, dynamic>();
        _siswa = (hasil[1] as List<dynamic>)
            .map((item) => (item as Map).cast<String, dynamic>())
            .toList();
        _kelas = (hasil[2] as List<dynamic>)
            .map((item) => (item as Map).cast<String, dynamic>())
            .toList();
        _kelasSaya = (hasil[3] as List<dynamic>)
            .map((item) => (item as Map).cast<String, dynamic>())
            .toList();
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  String get _namaGuru => (ApiClient.user?['nama'] as String?) ?? 'Guru';

  int get _totalSiswa => (_ringkasan?['totalSiswa'] as int?) ?? _siswa.length;
  int get _rataRata => (_ringkasan?['rataRataPoin'] as int?) ?? 0;
  int get _totalLencana => (_ringkasan?['totalLencanaDiberikan'] as int?) ?? 0;
  int get _aktifHariIni => (_ringkasan?['siswaAktifHariIni'] as int?) ?? 0;
  int get _totalKelas => (_ringkasan?['totalKelas'] as int?) ?? _kelas.length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(
        0xFFFFF3D6,
      ), // sama dengan ujung atas gradasi
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Dashboard Guru',
          style: GoogleFonts.baloo2(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: _kOrange,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded, color: _kBrown),
            onPressed: _logout,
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
            Positioned(
              top: -40,
              right: -40,
              child: _buildBubble(130, const Color(0xFFBFE0FF)),
            ),
            Positioned(
              bottom: 40,
              left: -30,
              child: _buildBubble(90, const Color(0xFFFFD966)),
            ),
            Positioned.fill(
              child: SafeArea(
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. SAPAAN
                        Text(
                          'Halo, $_namaGuru!',
                          style: GoogleFonts.baloo2(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                            color: _kBrown,
                          ),
                        ),
                        Text(
                          'Siap mengajar hari ini?',
                          style: GoogleFonts.baloo2(
                            fontSize: 16,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 20),

                        if (_loading)
                          const Padding(
                            padding: EdgeInsets.all(40),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (_error != null)
                          _buildInfoCard(_error!)
                        else ...[
                          // 2. STATISTIK
                          Row(
                            children: [
                              Expanded(
                                child: _buildStatCard(
                                  'Siswa Kelas',
                                  '$_totalSiswa',
                                  Icons.groups_rounded,
                                  _kBlue,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildStatCard(
                                  'Rata-rata Poin',
                                  '$_rataRata',
                                  Icons.bar_chart_rounded,
                                  _kGreen,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _buildStatCard(
                                  'Kelas',
                                  '$_totalKelas',
                                  Icons.class_rounded,
                                  _kOrange,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildStatCard(
                                  'Aktif Hari Ini',
                                  '$_aktifHariIni',
                                  Icons.bolt_rounded,
                                  _kRed,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Total lencana diberikan: $_totalLencana',
                            style: GoogleFonts.baloo2(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                            ),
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
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const SmartBoardMode(),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // 3b. KELAS SAYA (kode gabung untuk siswa)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Kelas Saya',
                                style: GoogleFonts.baloo2(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: _kBrown,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _membuatKelas ? null : _buatKelas,
                                icon: const Icon(Icons.add_rounded, size: 20),
                                label: Text(
                                  'Buat Kelas',
                                  style: GoogleFonts.baloo2(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (_kelasSaya.isEmpty)
                            _buildInfoCard(
                              'Belum ada kelas. Buat kelas untuk mendapatkan kode 6 karakter yang bisa dimasukkan siswa.',
                            )
                          else
                            ..._kelasSaya.map(_buildKelasGuruCard),
                          const SizedBox(height: 24),

                          // 4. PANTAUAN SISWA (hanya anggota kelas milik guru)
                          _buildJudulBagian(
                            'Siswa di Kelas Saya',
                            '${_siswa.length} siswa',
                          ),
                          const SizedBox(height: 12),
                          if (_siswa.isEmpty)
                            _buildInfoCard(
                              'Belum ada siswa yang bergabung ke kelas Anda. Bagikan kode kelas agar siswa bisa bergabung.',
                            )
                          else
                            ..._siswa.take(8).map((siswa) {
                              return _buildStudentCard(siswa);
                            }),
                          const SizedBox(height: 12),

                          // 5. RINGKASAN KELAS
                          _buildJudulBagian('Ringkasan Kelas', null),
                          const SizedBox(height: 12),
                          if (_kelas.isEmpty)
                            _buildInfoCard('Belum ada kelas.')
                          else
                            ..._kelas.map((kelas) {
                              return _buildMaterialCard(
                                (kelas['kelas'] as String?) ?? '-',
                                '${kelas['jumlahSiswa'] ?? 0} siswa',
                                '${kelas['rataRataPoin'] ?? 0} poin',
                              );
                            }),
                          const SizedBox(height: 20),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _logout() async {
    await ApiClient.clearSession();
    await googleAuthBawaan.keluar();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const WelcomeScreen()),
      (route) => false,
    );
  }

  // Lingkaran dekorasi
  Widget _buildBubble(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withOpacity(0.4),
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _buildInfoCard(String teks) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFE3A3), width: 3),
      ),
      child: Text(
        teks,
        textAlign: TextAlign.center,
        style: GoogleFonts.baloo2(fontSize: 15, color: _kBrown),
      ),
    );
  }

  // Judul bagian, dengan teks kecil di kanan (boleh kosong)
  Widget _buildJudulBagian(String judul, String? aksi) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          judul,
          style: GoogleFonts.baloo2(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: _kBrown,
          ),
        ),
        if (aksi != null)
          Text(
            aksi,
            style: GoogleFonts.baloo2(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _kOrange,
            ),
          ),
      ],
    );
  }

  // Kartu statistik
  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.4), width: 3),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.3), offset: const Offset(0, 5)),
        ],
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
                  style: GoogleFonts.baloo2(
                    fontSize: 13,
                    height: 1.0,
                    color: Colors.grey.shade600,
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.baloo2(
                    fontSize: 28,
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
              style: GoogleFonts.baloo2(
                fontSize: 13,
                height: 1.1,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Kartu siswa dengan label hasil leveling
  Widget _buildStudentCard(Map<String, dynamic> siswa) {
    final String nama = (siswa['nama'] as String?) ?? 'Siswa';
    final int skor = (siswa['totalPoin'] as num?)?.toInt() ?? 0;
    final String label = (siswa['label'] as String?) ?? 'Butuh Bimbingan';
    final String? kelas = siswa['kelas'] as String?;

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

    return GestureDetector(
      onTap: () => _showDetailSiswa((siswa['id'] as String?) ?? ''),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: labelColor.withOpacity(0.35), width: 3),
          boxShadow: [
            BoxShadow(
              color: labelColor.withOpacity(0.2),
              offset: const Offset(0, 4),
            ),
          ],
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
                      const Icon(
                        Icons.star_rounded,
                        color: Color(0xFFFFB400),
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '$skor Poin${kelas != null ? " • $kelas" : ""}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.baloo2(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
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
                    style: GoogleFonts.baloo2(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: labelColor,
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

  Future<void> _showDetailSiswa(String id) async {
    if (id.isEmpty) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) =>
          const Center(child: CircularProgressIndicator(color: _kOrange)),
    );

    try {
      final detail = await JafunApi.guruSiswaDetail(id);
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      await showDialog(
        context: context,
        builder: (dialogContext) => _dialogDetailSiswa(detail),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: const Color(0xFFD1604A),
        ),
      );
    }
  }

  Widget _dialogDetailSiswa(Map<String, dynamic> detail) {
    final lencana = (detail['lencana'] as List<dynamic>? ?? const []);
    final progres = (detail['progresSet'] as List<dynamic>? ?? const []);
    final skorGame = (detail['skorGame'] as List<dynamic>? ?? const []);

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFFFFD966), width: 3),
      ),
      title: Text(
        (detail['nama'] as String?) ?? 'Detail Siswa',
        style: GoogleFonts.baloo2(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: _kOrange,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${detail['kelas'] ?? '-'} • ${detail['totalPoin'] ?? 0} poin • Level ${detail['level'] ?? 1}',
              style: GoogleFonts.baloo2(fontSize: 14, color: _kBrown),
            ),
            const SizedBox(height: 12),
            Text(
              'Progres Belajar',
              style: GoogleFonts.baloo2(
                fontWeight: FontWeight.w800,
                color: _kBrown,
              ),
            ),
            if (progres.isEmpty)
              Text(
                'Belum ada progres.',
                style: GoogleFonts.baloo2(color: Colors.grey),
              ),
            ...progres.map((item) {
              final modul = (item as Map).cast<String, dynamic>();
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${modul['judul']}: ${modul['selesai']}/${modul['totalKartu']} (${modul['persen']}%)',
                  style: GoogleFonts.baloo2(fontSize: 14),
                ),
              );
            }),
            const SizedBox(height: 12),
            Text(
              'Lencana',
              style: GoogleFonts.baloo2(
                fontWeight: FontWeight.w800,
                color: _kBrown,
              ),
            ),
            if (lencana.isEmpty)
              Text(
                'Belum ada lencana.',
                style: GoogleFonts.baloo2(color: Colors.grey),
              ),
            ...lencana.map((item) {
              final badge = (item as Map).cast<String, dynamic>();
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '🏅 ${badge['judul']}',
                  style: GoogleFonts.baloo2(fontSize: 14),
                ),
              );
            }),
            const SizedBox(height: 12),
            Text(
              'Skor Game',
              style: GoogleFonts.baloo2(
                fontWeight: FontWeight.w800,
                color: _kBrown,
              ),
            ),
            if (skorGame.isEmpty)
              Text(
                'Belum pernah bermain.',
                style: GoogleFonts.baloo2(color: Colors.grey),
              ),
            ...skorGame.map((item) {
              final game = (item as Map).cast<String, dynamic>();
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${game['game']}: ${game['terbaik']} (${game['jumlahMain']}x main)',
                  style: GoogleFonts.baloo2(fontSize: 14),
                ),
              );
            }),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Tutup', style: GoogleFonts.baloo2(fontSize: 16)),
        ),
      ],
    );
  }

  Widget _buildKelasGuruCard(Map<String, dynamic> kelas) {
    final id = (kelas['id'] as String?) ?? '';
    final nama = (kelas['nama'] as String?) ?? '-';
    final kode = (kelas['kode'] as String?) ?? '-';
    final jumlah = (kelas['jumlahSiswa'] as num?)?.toInt() ?? 0;
    final siswa = ((kelas['siswa'] as List<dynamic>?) ?? const [])
        .map((item) => (item as Map).cast<String, dynamic>())
        .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _kGreen.withOpacity(0.45), width: 3),
        boxShadow: [
          BoxShadow(
            color: _kGreen.withOpacity(0.2),
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _kGreen,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(color: _kGreenDark, offset: Offset(0, 3)),
                  ],
                ),
                child: const Icon(
                  Icons.class_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama,
                      style: GoogleFonts.baloo2(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        color: _kBrown,
                      ),
                    ),
                    Text(
                      '$jumlah siswa bergabung',
                      style: GoogleFonts.baloo2(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              if (jumlah > 0)
                TextButton(
                  onPressed: () =>
                      _tampilkanAnggotaKelas(nama, kode, siswa, id),
                  child: Text(
                    'Lihat',
                    style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3D6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.key_rounded, color: _kOrange, size: 18),
                const SizedBox(width: 6),
                Text(
                  'Kode gabung: ',
                  style: GoogleFonts.baloo2(fontSize: 13, color: _kBrown),
                ),
                Text(
                  kode,
                  style: GoogleFonts.baloo2(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: _kOrange,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => KelolaFlashcardKelasScreen(
                          kelasId: id,
                          kelasNama: nama,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.style_rounded, size: 18),
                  label: const Text('Flashcard'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _kBlueDark,
                    side: const BorderSide(color: _kBlue, width: 2),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => KelolaModulKelasScreen(
                          kelasId: id,
                          kelasNama: nama,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.menu_book_rounded, size: 18),
                  label: const Text('Modul'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _kOrange,
                    side: const BorderSide(color: _kOrange, width: 2),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _buatKelas() async {
    final controller = TextEditingController();
    final nama = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFFFD966), width: 3),
        ),
        title: Text(
          'Buat Kelas',
          style: GoogleFonts.baloo2(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: _kOrange,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(
            hintText: 'Contoh: 5A',
            labelText: 'Nama kelas',
          ),
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('Batal', style: GoogleFonts.baloo2(fontSize: 15)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(
              'Buat',
              style: GoogleFonts.baloo2(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || nama == null) return;
    final namaRapi = nama.trim();
    if (namaRapi.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Nama kelas wajib diisi.')));
      return;
    }

    setState(() => _membuatKelas = true);
    try {
      final data = await JafunApi.guruBuatKelas(namaRapi);
      if (!mounted) return;
      setState(() => _membuatKelas = false);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Kelas ${data['nama']} dibuat. Kode gabung: ${data['kode']}',
          ),
          backgroundColor: _kGreenDark,
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _membuatKelas = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: const Color(0xFFD1604A),
        ),
      );
    }
  }

  void _tampilkanAnggotaKelas(
    String namaKelas,
    String kode,
    List<Map<String, dynamic>> siswa,
    String id,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFFFD966), width: 3),
        ),
        title: Text(
          'Kelas $namaKelas',
          style: GoogleFonts.baloo2(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: _kOrange,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kode gabung: $kode',
                style: GoogleFonts.baloo2(
                  fontWeight: FontWeight.w800,
                  color: _kBrown,
                ),
              ),
              const SizedBox(height: 10),
              if (siswa.isEmpty)
                Text(
                  'Belum ada siswa.',
                  style: GoogleFonts.baloo2(color: Colors.grey),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: siswa.length,
                    itemBuilder: (context, index) {
                      final item = siswa[index];
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.face_rounded, color: _kBlue),
                        title: Text(
                          (item['nama'] as String?) ?? 'Siswa',
                          style: GoogleFonts.baloo2(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${item['totalPoin'] ?? 0} poin • ${item['label'] ?? '-'}',
                          style: GoogleFonts.baloo2(fontSize: 12),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('Tutup', style: GoogleFonts.baloo2(fontSize: 16)),
          ),
        ],
      ),
    );
  }

  // Kartu kelas
  Widget _buildMaterialCard(String judul, String tipe, String progress) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _kBlue.withOpacity(0.35), width: 3),
        boxShadow: [
          BoxShadow(color: _kBlue.withOpacity(0.2), offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _kBlue,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(color: _kBlueDark, offset: Offset(0, 3)),
              ],
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              color: Colors.white,
              size: 26,
            ),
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
                  style: GoogleFonts.baloo2(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
          Text(
            progress,
            style: GoogleFonts.baloo2(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _kGreenDark,
            ),
          ),
        ],
      ),
    );
  }
}
