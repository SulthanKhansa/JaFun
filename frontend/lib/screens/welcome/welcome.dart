import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../admin/admin_login.dart';
import '../auth/login/userlogin.dart';
import '../auth/login/gurulogin.dart';
import '../auth/register/userregister.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Scaffold = kerangka halaman (Modul 4.2.2)
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        // Latar gradasi warna hangat
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF3D6), Color(0xFFFFE3D3)],
          ),
        ),
        // Stack = menumpuk widget (Modul 4.4.4): lingkaran dekorasi di belakang, isi di depan
        child: Stack(
          children: [
            Positioned(top: -40, left: -40, child: _buildBubble(140, const Color(0xFFFFD966))),
            Positioned(top: 120, right: -30, child: _buildBubble(90, const Color(0xFFFFB5A0))),
            Positioned(bottom: -50, right: -30, child: _buildBubble(160, const Color(0xFFBFE0FF))),
            Positioned(bottom: 140, left: -25, child: _buildBubble(70, const Color(0xFFC8F0C0))),

            SafeArea(
              // Center + SingleChildScrollView (Modul 4.4.1 dan 4.4.5)
              child: Center(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // 1. MASKOT
                        _buildMaskot(),
                        const SizedBox(height: 24),

                        // 2. JUDUL
                        Text(
                          'JaFun',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.baloo2(
                            fontSize: 46,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFFE08A00),
                          ),
                        ),
                        Text(
                          'Belajar Aksara Jawa\njadi mudah dan menyenangkan',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.baloo2(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF5A4A3A),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // 3. KARTU AKSARA HIASAN
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildAksaraTile('ꦲ', const Color(0xFFFF8B73)),
                            _buildAksaraTile('ꦤ', const Color(0xFFFFC53D)),
                            _buildAksaraTile('ꦕ', const Color(0xFF6BCB77)),
                            _buildAksaraTile('ꦫ', const Color(0xFF5AA9F0)),
                            _buildAksaraTile('ꦏ', const Color(0xFFB388EB)),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // 4. TOMBOL SUARA (menampilkan SnackBar - Modul 5.2.2)
                        TextButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Sugeng Rawuh ing JaFun')),
                            );
                          },
                          icon: const Icon(Icons.volume_up_rounded, color: Color(0xFFE08A00)),
                          label: Text(
                            'Dengarkan Pelafalan',
                            style: GoogleFonts.baloo2(
                              color: const Color(0xFFE08A00),
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // 5. TOMBOL MASUK & DAFTAR (Navigator.push - Modul 5.3.4)
                        _buildTombol(
                          label: 'MASUK AKUN',
                          icon: Icons.play_arrow_rounded,
                          color: const Color(0xFFFFB400),
                          shadow: const Color(0xFFC98A00),
                          onPressed: () {
                            Navigator.push(context,
                                MaterialPageRoute(builder: (context) => const UserLoginScreen()));
                          },
                        ),
                        const SizedBox(height: 18),
                        _buildTombol(
                          label: 'DAFTAR AKUN BARU',
                          icon: Icons.person_add_rounded,
                          color: const Color(0xFFFF8B73),
                          shadow: const Color(0xFFD1604A),
                          onPressed: () {
                            Navigator.push(context,
                                MaterialPageRoute(builder: (context) => const UserRegisterScreen()));
                          },
                        ),
                        const SizedBox(height: 18),

                        // 6. PORTAL GURU
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(context,
                                MaterialPageRoute(builder: (context) => const GuruLoginScreen()));
                          },
                          icon: const Icon(Icons.school_rounded),
                          label: Text(
                            'Portal Guru',
                            style: GoogleFonts.baloo2(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white.withOpacity(0.7),
                            foregroundColor: const Color(0xFF1F3A5F),
                            side: const BorderSide(color: Color(0xFF9CC4F0), width: 2.5),
                            shape: const StadiumBorder(),
                          ),
                        ),
                        const SizedBox(height: 6),

                        // 7. PORTAL ADMIN (dibuat kecil agar tidak ramai)
                        TextButton.icon(
                          onPressed: () {
                            Navigator.push(context,
                                MaterialPageRoute(builder: (_) => const AdminLoginScreen()));
                          },
                          icon: const Icon(Icons.lock_outline_rounded, size: 16),
                          label: Text(
                            'Masuk Admin',
                            style: GoogleFonts.baloo2(fontSize: 13.5, fontWeight: FontWeight.w600),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF5A4A3A).withOpacity(0.65),
                          ),
                        ),
                        const SizedBox(height: 24),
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

  // Lingkaran dekorasi
  Widget _buildBubble(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withOpacity(0.45), shape: BoxShape.circle),
    );
  }

  // Maskot (nanti bisa diganti Image.asset - Modul 4.3.5)
  Widget _buildMaskot() {
    return Container(
      width: 160,
      height: 160,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE08A), Color(0xFFFFB400)],
        ),
        border: Border.all(color: Colors.white, width: 6),
        boxShadow: [
          BoxShadow(color: Colors.orange.withOpacity(0.35), blurRadius: 18, offset: const Offset(0, 10)),
        ],
      ),
      child: const Icon(Icons.pets_rounded, size: 88, color: Colors.white),
    );
  }

  // Satu kartu huruf aksara
  Widget _buildAksaraTile(String huruf, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: 52,
      height: 58,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: color.withOpacity(0.5), offset: const Offset(0, 4))],
      ),
      child: Text(huruf, style: GoogleFonts.notoSansJavanese(fontSize: 28, color: Colors.white)),
    );
  }

  // Tombol besar: ElevatedButton (Modul 4.3.3) dibungkus Container agar punya bayangan tebal
  Widget _buildTombol({
    required String label,
    required IconData icon,
    required Color color,
    required Color shadow,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 5))],
      ),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 28),
        label: Text(label, style: GoogleFonts.baloo2(fontSize: 19, fontWeight: FontWeight.w800)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        ),
      ),
    );
  }
}