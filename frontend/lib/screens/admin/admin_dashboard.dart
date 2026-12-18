import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/api_client.dart';
import 'admin_login.dart';
import 'admin_pages.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kYellow = Color(0xFFFFB400);
const _kCream = Color(0xFFFFF3D6);

class _MenuAdmin {
  const _MenuAdmin(this.label, this.icon);

  final String label;
  final IconData icon;
}

const _menu = <_MenuAdmin>[
  _MenuAdmin('Ringkasan', Icons.dashboard_rounded),
  _MenuAdmin('Pengguna', Icons.groups_rounded),
  _MenuAdmin('Modul PDF', Icons.picture_as_pdf_rounded),
  _MenuAdmin('Set Flashcard', Icons.style_rounded),
  _MenuAdmin('Lencana', Icons.military_tech_rounded),
  _MenuAdmin('Skor Game', Icons.sports_esports_rounded),
  _MenuAdmin('Chatbot', Icons.chat_bubble_rounded),
];

/// Dashboard pengelola: sidebar permanen di layar lebar,
/// drawer di layar sempit.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _index = 0;

  String get _namaAdmin =>
      (ApiClient.user?['nama'] as String?) ?? 'Admin JaFun';

  Widget _halaman(int index) {
    return switch (index) {
      0 => const AdminRingkasanPage(key: ValueKey('ringkasan')),
      1 => const AdminPenggunaPage(key: ValueKey('pengguna')),
      2 => const AdminMateriPage(key: ValueKey('materi')),
      3 => const AdminSetPage(key: ValueKey('set')),
      4 => const AdminLencanaPage(key: ValueKey('lencana')),
      5 => const AdminSkorPage(key: ValueKey('skor')),
      _ => const AdminChatPage(key: ValueKey('chat')),
    };
  }

  Future<void> _logout() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Keluar dari panel?',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Kamu perlu masuk lagi untuk mengelola JaFun.',
          style: GoogleFonts.baloo2(fontSize: 14, color: _kBrown),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kAdminRed),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    await ApiClient.clearSession();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lebar = MediaQuery.sizeOf(context).width;

    if (lebar >= 900) {
      return Scaffold(
        backgroundColor: _kCream,
        body: Row(
          children: [
            SizedBox(
              width: 260,
              child: _Sidebar(
                index: _index,
                namaAdmin: _namaAdmin,
                onPilih: (i) => setState(() => _index = i),
                onLogout: _logout,
              ),
            ),
            Expanded(
              child: _LatarKonten(child: _halaman(_index)),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: _kCream,
      drawer: Drawer(
        child: _Sidebar(
          index: _index,
          namaAdmin: _namaAdmin,
          onPilih: (i) {
            setState(() => _index = i);
            Navigator.pop(context);
          },
          onLogout: () {
            Navigator.pop(context);
            _logout();
          },
        ),
      ),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: _kBrown,
        title: Text(
          _menu[_index].label,
          style: GoogleFonts.baloo2(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: _kOrange,
          ),
        ),
      ),
      body: _LatarKonten(child: _halaman(_index)),
    );
  }
}

class _LatarKonten extends StatelessWidget {
  const _LatarKonten({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF3D6), Color(0xFFFFE3D3)],
        ),
      ),
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: SizedBox.expand(child: child),
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.index,
    required this.namaAdmin,
    required this.onPilih,
    required this.onLogout,
  });

  final int index;
  final String namaAdmin;
  final ValueChanged<int> onPilih;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF5A4A3A), Color(0xFF6E5A47)],
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFFE08A), _kYellow],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white, width: 2.5),
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'JaFun',
                        style: GoogleFonts.baloo2(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          height: 1,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'Admin Panel',
                        style: GoogleFonts.baloo2(
                          fontSize: 12.5,
                          color: const Color(0xFFFFE08A),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white24, height: 1),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _menu.length,
                itemBuilder: (context, i) {
                  final aktif = i == index;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: aktif
                          ? _kOrange
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => onPilih(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _menu[i].icon,
                                size: 22,
                                color: aktif
                                    ? Colors.white
                                    : const Color(0xFFFFF3D6),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _menu[i].label,
                                style: GoogleFonts.baloo2(
                                  fontSize: 15.5,
                                  fontWeight: aktif
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: aktif
                                      ? Colors.white
                                      : const Color(0xFFFFF3D6),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(color: Colors.white24, height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.white.withOpacity(0.18),
                    child: const Icon(
                      Icons.person_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          namaAdmin,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.baloo2(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Administrator',
                          style: GoogleFonts.baloo2(
                            fontSize: 11.5,
                            color: const Color(0xFFFFE08A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Keluar',
                    onPressed: onLogout,
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: Color(0xFFFFF3D6),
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
