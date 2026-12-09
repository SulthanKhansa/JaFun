import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PeringkatPage extends StatefulWidget {
  const PeringkatPage({super.key});

  @override
  State<PeringkatPage> createState() => _PeringkatPageState();
}

class _PeringkatPageState extends State<PeringkatPage> {
  // true = peringkat global, false = peringkat kelas
  bool _isGlobal = true;

  // Data peringkat global
  final List<Map<String, dynamic>> _globalPlayers = [
    {'rank': 1, 'name': 'Siti Aminah', 'score': 1800, 'isMe': false},
    {'rank': 2, 'name': 'Bima Sena', 'score': 1250, 'isMe': true},
    {'rank': 3, 'name': 'Andi Pratama', 'score': 1100, 'isMe': false},
    {'rank': 4, 'name': 'Rina Wulandari', 'score': 950, 'isMe': false},
    {'rank': 5, 'name': 'Joko Susilo', 'score': 800, 'isMe': false},
    {'rank': 6, 'name': 'Lani Kusuma', 'score': 750, 'isMe': false},
  ];

  // Data peringkat kelas
  final List<Map<String, dynamic>> _kelasPlayers = [
    {'rank': 1, 'name': 'Bima Sena', 'score': 1250, 'isMe': true},
    {'rank': 2, 'name': 'Rina Wulandari', 'score': 950, 'isMe': false},
    {'rank': 3, 'name': 'Andi Pratama', 'score': 600, 'isMe': false},
  ];

  @override
  Widget build(BuildContext context) {
    // Pilih data sesuai tombol yang aktif
    final currentPlayers = _isGlobal ? _globalPlayers : _kelasPlayers;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 18),

            // Tombol pilihan Global / Kelas
            Row(
              children: [
                Expanded(child: _buildToggleButton('Peringkat Global', true)),
                const SizedBox(width: 10),
                Expanded(child: _buildToggleButton('Peringkat Kelas', false)),
              ],
            ),
            const SizedBox(height: 18),

            // Satu kartu untuk setiap pemain
            Column(
              children: currentPlayers.map((player) {
                return _buildRankCard(player);
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // 1. HEADER
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Papan Peringkat',
                style: GoogleFonts.baloo2(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFFE08A00),
                ),
              ),
              Text(
                'Kumpulkan poin dan raih peringkat teratas.',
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
          child: Icon(Icons.emoji_events_rounded, color: Colors.white, size: 26),
        ),
      ],
    );
  }

  // 2. TOMBOL PILIHAN: kuning kalau sedang aktif
  Widget _buildToggleButton(String label, bool untukGlobal) {
    final bool aktif = _isGlobal == untukGlobal;

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: aktif ? const Color(0xFFFFB400) : Colors.white,
        foregroundColor: aktif ? Colors.white : Colors.grey,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: () {
        // setState membuat halaman dibangun ulang dengan data baru
        setState(() {
          _isGlobal = untukGlobal;
        });
      },
      child: Text(
        label,
        style: GoogleFonts.baloo2(fontSize: 15, fontWeight: FontWeight.w800),
      ),
    );
  }

  // 3. KARTU PERINGKAT (dipakai berulang untuk tiap pemain)
  Widget _buildRankCard(Map<String, dynamic> player) {
    final bool isMe = player['isMe'];
    final int rank = player['rank'];

    // Tiga besar berwarna orange, sisanya abu-abu
    final Color warnaRank = rank <= 3 ? const Color(0xFFE08A00) : Colors.grey;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        // Kartu milik kita diberi warna berbeda
        color: isMe ? const Color(0xFFFFF3D6) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isMe ? const Color(0xFFFFB400) : const Color(0xFFFFE3A3),
          width: 3,
        ),
        boxShadow: const [BoxShadow(color: Color(0xFFFFE3A3), offset: Offset(0, 5))],
      ),
      child: Row(
        children: [
          // Nomor peringkat
          SizedBox(
            width: 32,
            child: Text(
              '$rank',
              textAlign: TextAlign.center,
              style: GoogleFonts.baloo2(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: warnaRank,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Ikon pemain
          Icon(Icons.person_rounded, color: warnaRank, size: 36),
          const SizedBox(width: 12),

          // Nama pemain
          Expanded(
            child: Text(
              isMe ? '${player['name']} (Kamu)' : player['name'],
              style: GoogleFonts.baloo2(
                fontSize: 17,
                fontWeight: isMe ? FontWeight.w800 : FontWeight.w600,
                color: const Color(0xFF5A4A3A),
              ),
            ),
          ),

          // Poin
          Text(
            '${player['score']}',
            style: GoogleFonts.baloo2(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFE08A00),
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.star_rounded, size: 20, color: Color(0xFFFFB400)),
        ],
      ),
    );
  }
}