import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/api_client.dart';
import '../../services/jafun_api.dart';

// Palet warna yang sama dengan halaman siswa/guru.
const kAdminOrange = Color(0xFFE08A00);
const kAdminBrown = Color(0xFF5A4A3A);
const kAdminYellow = Color(0xFFFFB400);
const kAdminCream = Color(0xFFFFF3D6);
const kAdminBorder = Color(0xFFFFE3A3);
const kAdminGreen = Color(0xFF3FA34D);
const kAdminRed = Color(0xFFD1604A);
const kAdminBlue = Color(0xFF2B75B8);

/// Kerangka seragam untuk setiap halaman admin: judul + tombol muat ulang.
class AdminPageScaffold extends StatelessWidget {
  const AdminPageScaffold({
    super.key,
    required this.judul,
    required this.deskripsi,
    required this.child,
    this.aksi,
    this.onRefresh,
  });

  final String judul;
  final String deskripsi;
  final Widget child;
  final Widget? aksi;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final konten = ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: GoogleFonts.baloo2(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                      color: kAdminBrown,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    deskripsi,
                    style: GoogleFonts.baloo2(
                      fontSize: 14,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            if (aksi != null) aksi!,
            if (onRefresh != null)
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, color: kAdminOrange),
              ),
          ],
        ),
        const SizedBox(height: 18),
        child,
      ],
    );

    if (onRefresh == null) return konten;
    return RefreshIndicator(onRefresh: onRefresh!, child: konten);
  }
}

/// Kartu putih bergaris krem, dipakai di semua halaman admin.
class AdminCard extends StatelessWidget {
  const AdminCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kAdminBorder, width: 2.5),
      ),
      child: child,
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.loading, required this.error, this.child});

  final bool loading;
  final String? error;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null) {
      return AdminCard(
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: kAdminRed),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                error!,
                style: GoogleFonts.baloo2(fontSize: 14, color: kAdminBrown),
              ),
            ),
          ],
        ),
      );
    }
    return child ?? const SizedBox.shrink();
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.warna,
    this.icon,
  });

  final String label;
  final Color warna;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: warna.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: warna),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: GoogleFonts.baloo2(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: warna,
            ),
          ),
        ],
      ),
    );
  }
}

String _tanggal(dynamic iso) {
  if (iso is! String) return '-';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return '-';
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${dua(dt.day)}/${dua(dt.month)}/${dt.year} ${dua(dt.hour)}:${dua(dt.minute)}';
}

String _inisial(String nama) {
  final bersih = nama.trim();
  return bersih.isEmpty ? '?' : bersih.characters.first.toUpperCase();
}

// ---------------------------------------------------------------------------
// Ringkasan
// ---------------------------------------------------------------------------
class AdminRingkasanPage extends StatefulWidget {
  const AdminRingkasanPage({super.key});

  @override
  State<AdminRingkasanPage> createState() => _AdminRingkasanPageState();
}

class _AdminRingkasanPageState extends State<AdminRingkasanPage> {
  Map<String, dynamic>? _data;
  bool _loading = true;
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
      final data = await JafunApi.adminRingkasan();
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  int _angka(String key) => (_data?[key] as num?)?.toInt() ?? 0;

  @override
  Widget build(BuildContext context) {
    return AdminPageScaffold(
      judul: 'Ringkasan',
      deskripsi: 'Gambaran singkat seluruh aktivitas JaFun.',
      onRefresh: _load,
      child: _Status(
        loading: _loading,
        error: _error,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, box) {
                final kolom = box.maxWidth >= 640 ? 4 : 2;
                return GridView.count(
                  crossAxisCount: kolom,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.25,
                  children: [
                    _kartu('Siswa', _angka('totalSiswa'), Icons.groups_rounded,
                        kAdminBlue),
                    _kartu('Guru', _angka('totalGuru'),
                        Icons.school_rounded, kAdminGreen),
                    _kartu('Admin', _angka('totalAdmin'),
                        Icons.admin_panel_settings_rounded, kAdminOrange),
                    _kartu('Belum Verifikasi', _angka('belumVerifikasi'),
                        Icons.mark_email_unread_rounded, kAdminRed),
                    _kartu('Modul', _angka('totalModul'),
                        Icons.menu_book_rounded, kAdminBrown),
                    _kartu('Aksara', _angka('totalAksara'),
                        Icons.translate_rounded, kAdminBlue),
                    _kartu('Lencana', _angka('totalLencana'),
                        Icons.military_tech_rounded, kAdminYellow),
                    _kartu('Skor Game', _angka('totalSkor'),
                        Icons.sports_esports_rounded, kAdminGreen),
                    _kartu('Pesan Chatbot', _angka('totalChat'),
                        Icons.chat_bubble_rounded, kAdminOrange),
                    _kartu('Total Poin', _angka('totalPoin'),
                        Icons.star_rounded, kAdminYellow),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            AdminCard(
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: kAdminCream,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.lightbulb_rounded,
                        color: kAdminOrange),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Gunakan menu di samping untuk mengelola pengguna, '
                      'memantau modul, lencana, skor game, dan riwayat chatbot.',
                      style: GoogleFonts.baloo2(
                        fontSize: 14,
                        height: 1.35,
                        color: kAdminBrown,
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

  Widget _kartu(String label, int nilai, IconData icon, Color warna) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kAdminBorder, width: 2.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: warna.withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: warna, size: 22),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$nilai',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.baloo2(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  color: kAdminBrown,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.baloo2(
                  fontSize: 12.5,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pengguna
// ---------------------------------------------------------------------------
class AdminPenggunaPage extends StatefulWidget {
  const AdminPenggunaPage({super.key});

  @override
  State<AdminPenggunaPage> createState() => _AdminPenggunaPageState();
}

class _AdminPenggunaPageState extends State<AdminPenggunaPage> {
  final _cariController = TextEditingController();
  List<Map<String, dynamic>> _users = const [];
  String? _role;
  int _page = 1;
  int _total = 0;
  static const _limit = 10;
  bool _loading = true;
  String? _error;
  String? _idProses;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await JafunApi.adminUsers(
        role: _role,
        cari: _cariController.text.trim(),
        page: _page,
        limit: _limit,
      );
      if (!mounted) return;
      setState(() {
        _users = (data['data'] as List<dynamic>)
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();
        _total = (data['total'] as num?)?.toInt() ?? _users.length;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _cari() async {
    _page = 1;
    await _load();
  }

  void _pilihRole(String? role) {
    setState(() {
      _role = role;
      _page = 1;
    });
    _load();
  }

  Future<void> _ubahRole(Map<String, dynamic> user) async {
    final hasil = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(
          'Ubah role ${user['nama']}',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
        ),
        children: [
          for (final role in const ['SISWA', 'GURU', 'ADMIN'])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, role),
              child: Row(
                children: [
                  Icon(
                    user['role'] == role
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: kAdminOrange,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    role,
                    style: GoogleFonts.baloo2(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: kAdminBrown,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    if (hasil == null || hasil == user['role']) return;
    await _aksi(
      user,
      body: {'role': hasil},
      pesanSukses: 'Role diubah menjadi $hasil',
    );
  }

  Future<void> _toggleVerifikasi(Map<String, dynamic> user) async {
    final verified = user['emailVerified'] == true;
    await _aksi(
      user,
      body: {'emailVerified': !verified},
      pesanSukses: verified
          ? 'Verifikasi email dibatalkan'
          : 'Email ditandai terverifikasi',
    );
  }

  Future<void> _hapus(Map<String, dynamic> user) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Hapus pengguna?',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
        ),
        content: Text(
          '${user['nama']} (${user['email'] ?? 'tanpa email'}) akan dihapus '
          'beserta seluruh progres, skor, dan lencananya.',
          style: GoogleFonts.baloo2(fontSize: 14, color: kAdminBrown),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kAdminRed),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    setState(() => _idProses = user['id'] as String?);
    try {
      await JafunApi.adminHapusUser(user['id'] as String);
      _pesan('Pengguna dihapus', sukses: true);
      await _load();
    } on ApiException catch (e) {
      _pesan(e.message);
    } finally {
      if (mounted) setState(() => _idProses = null);
    }
  }

  Future<void> _aksi(
    Map<String, dynamic> user, {
    required Map<String, dynamic> body,
    required String pesanSukses,
  }) async {
    setState(() => _idProses = user['id'] as String?);
    try {
      await JafunApi.adminUbahUser(user['id'] as String, body);
      _pesan(pesanSukses, sukses: true);
      await _load();
    } on ApiException catch (e) {
      _pesan(e.message);
    } finally {
      if (mounted) setState(() => _idProses = null);
    }
  }

  void _pesan(String teks, {bool sukses = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(teks),
        backgroundColor: sukses ? kAdminGreen : kAdminRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final halamanMaks = (_total / _limit).ceil().clamp(1, 9999);
    return AdminPageScaffold(
      judul: 'Pengguna',
      deskripsi: 'Cari, ubah role, verifikasi, atau hapus akun.',
      onRefresh: _load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminCard(
            child: Column(
              children: [
                TextField(
                  controller: _cariController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _cari(),
                  decoration: InputDecoration(
                    hintText: 'Cari nama, email, NISN, kelas...',
                    hintStyle: GoogleFonts.baloo2(
                      fontSize: 14,
                      color: Colors.grey.shade400,
                    ),
                    prefixIcon:
                        const Icon(Icons.search_rounded, color: kAdminOrange),
                    suffixIcon: IconButton(
                      tooltip: 'Cari',
                      icon: const Icon(Icons.arrow_forward_rounded,
                          color: kAdminOrange),
                      onPressed: _cari,
                    ),
                    filled: true,
                    fillColor: const Color(0xFFFFF8E8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                          color: Color(0xFFFFD966), width: 2),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                          color: Color(0xFFFFD966), width: 2),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                          color: kAdminYellow, width: 2.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _filterChip('Semua', null),
                    _filterChip('Siswa', 'SISWA'),
                    _filterChip('Guru', 'GURU'),
                    _filterChip('Admin', 'ADMIN'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Menampilkan ${_users.length} dari $_total pengguna',
            style: GoogleFonts.baloo2(
              fontSize: 13,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 10),
          _Status(
            loading: _loading,
            error: _error,
            child: Column(
              children: [
                for (final user in _users) ...[
                  _buildUserCard(user),
                  const SizedBox(height: 10),
                ],
                if (_users.isEmpty)
                  AdminCard(
                    child: Center(
                      child: Text(
                        'Tidak ada pengguna yang cocok.',
                        style: GoogleFonts.baloo2(
                          fontSize: 14,
                          color: kAdminBrown,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (!_loading && _error == null && halamanMaks > 1) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Sebelumnya',
                  onPressed: _page > 1
                      ? () {
                          setState(() => _page--);
                          _load();
                        }
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  'Halaman $_page / $halamanMaks',
                  style: GoogleFonts.baloo2(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: kAdminBrown,
                  ),
                ),
                IconButton(
                  tooltip: 'Berikutnya',
                  onPressed: _page < halamanMaks
                      ? () {
                          setState(() => _page++);
                          _load();
                        }
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _filterChip(String label, String? role) {
    final aktif = _role == role;
    return ChoiceChip(
      label: Text(
        label,
        style: GoogleFonts.baloo2(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: aktif ? Colors.white : kAdminBrown,
        ),
      ),
      selected: aktif,
      onSelected: (_) => _pilihRole(role),
      selectedColor: kAdminOrange,
      backgroundColor: kAdminCream,
      side: BorderSide(color: aktif ? kAdminOrange : kAdminBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    final role = (user['role'] as String?) ?? 'SISWA';
    final verified = user['emailVerified'] == true;
    final warnaRole = switch (role) {
      'ADMIN' => kAdminOrange,
      'GURU' => kAdminGreen,
      _ => kAdminBlue,
    };
    final sedangProses = _idProses == user['id'];

    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: warnaRole.withOpacity(0.15),
                child: Text(
                  _inisial((user['nama'] as String?) ?? ''),
                  style: GoogleFonts.baloo2(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: warnaRole,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (user['nama'] as String?) ?? '-',
                      style: GoogleFonts.baloo2(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: kAdminBrown,
                      ),
                    ),
                    Text(
                      (user['email'] as String?) ?? 'tanpa email',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.baloo2(
                        fontSize: 12.5,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              if (sedangProses)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                )
              else
                PopupMenuButton<String>(
                  tooltip: 'Aksi',
                  icon: const Icon(Icons.more_vert_rounded, color: kAdminBrown),
                  onSelected: (aksi) {
                    if (aksi == 'role') _ubahRole(user);
                    if (aksi == 'verifikasi') _toggleVerifikasi(user);
                    if (aksi == 'hapus') _hapus(user);
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'role',
                      child: Text('Ubah role'),
                    ),
                    PopupMenuItem(
                      value: 'verifikasi',
                      child: Text(
                        verified
                            ? 'Batalkan verifikasi email'
                            : 'Tandai terverifikasi',
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'hapus',
                      child: Text('Hapus pengguna'),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _Chip(label: role, warna: warnaRole),
              _Chip(
                label: verified ? 'Terverifikasi' : 'Belum verifikasi',
                warna: verified ? kAdminGreen : kAdminRed,
                icon: verified
                    ? Icons.verified_rounded
                    : Icons.mark_email_unread_rounded,
              ),
              if ((user['kelas'] as String?)?.isNotEmpty ?? false)
                _Chip(
                  label: user['kelas'] as String,
                  warna: kAdminBlue,
                  icon: Icons.class_rounded,
                ),
              if ((user['nisn'] as String?)?.isNotEmpty ?? false)
                _Chip(
                  label: 'NISN ${user['nisn']}',
                  warna: kAdminBrown,
                  icon: Icons.badge_rounded,
                ),
              _Chip(
                label: '${user['totalPoin'] ?? 0} poin',
                warna: kAdminYellow,
                icon: Icons.star_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Modul
// ---------------------------------------------------------------------------
class AdminModulPage extends StatefulWidget {
  const AdminModulPage({super.key});

  @override
  State<AdminModulPage> createState() => _AdminModulPageState();
}

class _AdminModulPageState extends State<AdminModulPage> {
  List<Map<String, dynamic>> _modul = const [];
  bool _loading = true;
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
      final data = await JafunApi.adminModul();
      if (!mounted) return;
      setState(() {
        _modul = data
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminPageScaffold(
      judul: 'Modul',
      deskripsi: 'Daftar modul pembelajaran beserta jumlah aksara.',
      onRefresh: _load,
      child: _Status(
        loading: _loading,
        error: _error,
        child: Column(
          children: [
            for (final modul in _modul) ...[
              AdminCard(
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: kAdminCream,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${modul['urutan'] ?? '-'}',
                        style: GoogleFonts.baloo2(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: kAdminOrange,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (modul['judul'] as String?) ?? '-',
                            style: GoogleFonts.baloo2(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: kAdminBrown,
                            ),
                          ),
                          Text(
                            (modul['deskripsi'] as String?) ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.baloo2(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _Chip(
                      label:
                          '${(modul['_count'] as Map?)?['aksara'] ?? 0} aksara',
                      warna: kAdminBlue,
                      icon: Icons.translate_rounded,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Lencana
// ---------------------------------------------------------------------------
class AdminLencanaPage extends StatefulWidget {
  const AdminLencanaPage({super.key});

  @override
  State<AdminLencanaPage> createState() => _AdminLencanaPageState();
}

class _AdminLencanaPageState extends State<AdminLencanaPage> {
  List<Map<String, dynamic>> _lencana = const [];
  bool _loading = true;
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
      final data = await JafunApi.adminLencana();
      if (!mounted) return;
      setState(() {
        _lencana = data
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminPageScaffold(
      judul: 'Lencana',
      deskripsi: 'Lencana yang tersedia dan berapa kali diraih siswa.',
      onRefresh: _load,
      child: _Status(
        loading: _loading,
        error: _error,
        child: Column(
          children: [
            for (final lencana in _lencana) ...[
              AdminCard(
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: kAdminYellow.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.military_tech_rounded,
                        color: kAdminYellow,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (lencana['judul'] as String?) ?? '-',
                            style: GoogleFonts.baloo2(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: kAdminBrown,
                            ),
                          ),
                          Text(
                            (lencana['deskripsi'] as String?) ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.baloo2(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _Chip(
                      label:
                          '${(lencana['_count'] as Map?)?['userBadges'] ?? 0}x',
                      warna: kAdminGreen,
                      icon: Icons.people_rounded,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Skor game
// ---------------------------------------------------------------------------
class AdminSkorPage extends StatefulWidget {
  const AdminSkorPage({super.key});

  @override
  State<AdminSkorPage> createState() => _AdminSkorPageState();
}

class _AdminSkorPageState extends State<AdminSkorPage> {
  List<Map<String, dynamic>> _skor = const [];
  bool _loading = true;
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
      final data = await JafunApi.adminSkor(limit: 50);
      if (!mounted) return;
      setState(() {
        _skor = data
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminPageScaffold(
      judul: 'Skor Game',
      deskripsi: '50 permainan terakhir yang dicatat.',
      onRefresh: _load,
      child: _Status(
        loading: _loading,
        error: _error,
        child: Column(
          children: [
            for (final skor in _skor) ...[
              AdminCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ((skor['user'] as Map?)?['nama'] as String?) ??
                                '-',
                            style: GoogleFonts.baloo2(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: kAdminBrown,
                            ),
                          ),
                          Text(
                            '${(skor['game'] as String?) ?? '-'} • '
                            '${(skor['user'] as Map?)?['kelas'] ?? 'tanpa kelas'} • '
                            '${_tanggal(skor['createdAt'])}',
                            style: GoogleFonts.baloo2(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${skor['score'] ?? 0}',
                          style: GoogleFonts.baloo2(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: kAdminOrange,
                          ),
                        ),
                        Text(
                          '${skor['durationSec'] ?? 0} dtk',
                          style: GoogleFonts.baloo2(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_skor.isEmpty)
              AdminCard(
                child: Text(
                  'Belum ada skor game.',
                  style: GoogleFonts.baloo2(fontSize: 14, color: kAdminBrown),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Chatbot
// ---------------------------------------------------------------------------
class AdminChatPage extends StatefulWidget {
  const AdminChatPage({super.key});

  @override
  State<AdminChatPage> createState() => _AdminChatPageState();
}

class _AdminChatPageState extends State<AdminChatPage> {
  List<Map<String, dynamic>> _chat = const [];
  bool _loading = true;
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
      final data = await JafunApi.adminChat(limit: 50);
      if (!mounted) return;
      setState(() {
        _chat = data
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminPageScaffold(
      judul: 'Chatbot',
      deskripsi: '50 pesan terakhir antara siswa dan chatbot.',
      onRefresh: _load,
      child: _Status(
        loading: _loading,
        error: _error,
        child: Column(
          children: [
            for (final pesan in _chat) ...[
              _buildChatCard(pesan),
              const SizedBox(height: 8),
            ],
            if (_chat.isEmpty)
              AdminCard(
                child: Text(
                  'Belum ada percakapan chatbot.',
                  style: GoogleFonts.baloo2(fontSize: 14, color: kAdminBrown),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatCard(Map<String, dynamic> pesan) {
    final dariUser = pesan['role'] == 'USER';
    final nama = ((pesan['user'] as Map?)?['nama'] as String?) ?? '-';
    final kelas = (pesan['user'] as Map?)?['kelas'] ?? 'tanpa kelas';

    return AdminCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: (dariUser ? kAdminBlue : kAdminOrange)
                  .withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              dariUser
                  ? Icons.person_rounded
                  : Icons.smart_toy_rounded,
              size: 20,
              color: dariUser ? kAdminBlue : kAdminOrange,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$nama • $kelas',
                  style: GoogleFonts.baloo2(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: kAdminBrown,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  (pesan['pesan'] as String?) ?? '',
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.baloo2(
                    fontSize: 13.5,
                    height: 1.3,
                    color: Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _tanggal(pesan['createdAt']),
                  style: GoogleFonts.baloo2(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
