import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';

class PeringkatPage extends StatefulWidget {
  const PeringkatPage({super.key});

  @override
  State<PeringkatPage> createState() => _PeringkatPageState();
}

class _PeringkatPageState extends State<PeringkatPage> {
  // true = peringkat global, false = peringkat kelas
  bool _isGlobal = true;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _players = const [];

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
      final data = _isGlobal
          ? await JafunApi.peringkatGlobal()
          : await JafunApi.peringkatKelas();
      final list = (data['peringkat'] as List<dynamic>? ?? const [])
          .map((item) => (item as Map).cast<String, dynamic>())
          .toList();
      if (!mounted) return;
      setState(() {
        _players = list;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _players = const [];
        _loading = false;
      });
    }
  }

  void _gantiTab(bool untukGlobal) {
    if (_isGlobal == untukGlobal) return;
    setState(() => _isGlobal = untukGlobal);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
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

            if (_loading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _buildInfoCard(_error!, isError: true)
            else if (_players.isEmpty)
              _buildInfoCard(
                _isGlobal
                    ? 'Belum ada data peringkat.'
                    : 'Kamu belum terdaftar di kelas mana pun.',
              )
            else
              ..._players.map(_buildRankCard),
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

  Widget _buildInfoCard(String teks, {bool isError = false}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isError ? const Color(0xFFFFB5A0) : const Color(0xFFFFE3A3),
          width: 3,
        ),
      ),
      child: Text(
        teks,
        textAlign: TextAlign.center,
        style: GoogleFonts.baloo2(
          fontSize: 15,
          color: isError ? const Color(0xFFD1604A) : const Color(0xFF5A4A3A),
        ),
      ),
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
      onPressed: () => _gantiTab(untukGlobal),
      child: Text(
        label,
        style: GoogleFonts.baloo2(fontSize: 15, fontWeight: FontWeight.w800),
      ),
    );
  }

  // 3. KARTU PERINGKAT (dipakai berulang untuk tiap pemain)
  Widget _buildRankCard(Map<String, dynamic> player) {
    final bool isMe = (player['isMe'] as bool?) ?? false;
    final int rank = (player['rank'] as num?)?.toInt() ?? 0;
    final String nama = (player['nama'] as String?) ?? 'Siswa';
    final int score = (player['score'] as num?)?.toInt() ?? 0;
    final String? kelas = player['kelas'] as String?;
    final String label = (player['label'] as String?) ?? '';
    final String subjudul = [kelas ?? '', label]
        .where((item) => item.isNotEmpty)
        .join(' • ');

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMe ? '$nama (Kamu)' : nama,
                  style: GoogleFonts.baloo2(
                    fontSize: 17,
                    fontWeight: isMe ? FontWeight.w800 : FontWeight.w600,
                    color: const Color(0xFF5A4A3A),
                  ),
                ),
                if (subjudul.isNotEmpty)
                  Text(
                    subjudul,
                    style: GoogleFonts.baloo2(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
              ],
            ),
          ),

          // Poin
          Text(
            '$score',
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
