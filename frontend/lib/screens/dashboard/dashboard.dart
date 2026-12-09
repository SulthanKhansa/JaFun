import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'pages/beranda/beranda.dart';
import 'pages/belajar/belajar.dart';
import 'pages/game/game.dart';
import 'pages/peringkat/peringkat.dart';
import 'pages/chatbot/chatbot.dart';

class DashboardSiswaScreen extends StatefulWidget {
  const DashboardSiswaScreen({super.key});

  @override
  State<DashboardSiswaScreen> createState() => _DashboardSiswaScreenState();
}

class _DashboardSiswaScreenState extends State<DashboardSiswaScreen> {
  // Index tab yang sedang dipilih
  int _currentIndex = 0;

  // 5 halaman, urutannya sama dengan urutan tab di bawah
  late final List<Widget> _pages = [
    const BerandaPage(),
    const BelajarPage(),
    const MinigamePage(),
    const PeringkatPage(),
    ChatbotScreen(
      onBackToBeranda: () {
        setState(() {
          _currentIndex = 0;
        });
      },
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Latar gradasi + lingkaran dekorasi (Stack - Modul 4.4.4)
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
            // Halaman yang tampil mengikuti tab yang dipilih
            _pages[_currentIndex],
          ],
        ),
      ),

      // Bottom Navigation Bar
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFFE08A00),
        unselectedItemColor: Colors.grey,
        selectedLabelStyle: GoogleFonts.baloo2(fontSize: 12, fontWeight: FontWeight.w800),
        unselectedLabelStyle: GoogleFonts.baloo2(fontSize: 12, fontWeight: FontWeight.w600),
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Beranda'),
          BottomNavigationBarItem(icon: Icon(Icons.menu_book_rounded), label: 'Belajar'),
          BottomNavigationBarItem(icon: Icon(Icons.sports_esports_rounded), label: 'Minigame'),
          BottomNavigationBarItem(icon: Icon(Icons.emoji_events_rounded), label: 'Peringkat'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_rounded), label: 'Tanya'),
        ],
      ),
    );
  }

  // Lingkaran dekorasi
  Widget _buildBubble(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withOpacity(0.4), shape: BoxShape.circle),
    );
  }
}