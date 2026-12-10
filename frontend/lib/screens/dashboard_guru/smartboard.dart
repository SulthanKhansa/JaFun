import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../dashboard/pages/game/tulisaksara.dart';
import '../../services/api_client.dart';
import '../../services/jafun_api.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kBlue = Color(0xFF5AA9F0);
const _kGreen = Color(0xFF6BCB77);

class SmartBoardMode extends StatefulWidget {
  const SmartBoardMode({super.key});

  @override
  State<SmartBoardMode> createState() => _SmartBoardModeState();
}

class _SmartBoardModeState extends State<SmartBoardMode> {
  static const List<Color> _warna = [
    _kOrange,
    _kBlue,
    _kGreen,
    Colors.purple,
    Color(0xFFFF8B73),
  ];

  List<Map<String, dynamic>> _siswa = const [];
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
      final data = await JafunApi.guruSiswa();
      if (!mounted) return;
      setState(() {
        _siswa = data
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6),
      appBar: AppBar(
        title: Text(
          'Pilih Siswa (Mode Smart Board)',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.bold, color: _kOrange),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _kBrown),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text(
              'Siapa yang mau maju bermain?',
              style: GoogleFonts.baloo2(fontSize: 28, fontWeight: FontWeight.bold, color: _kBrown),
            ),
            const SizedBox(height: 20),

            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.baloo2(color: _kBrown),
                            ),
                          ),
                        )
                      : _siswa.isEmpty
                          ? Center(
                              child: Text(
                                'Belum ada siswa terdaftar.',
                                style: GoogleFonts.baloo2(color: Colors.grey.shade700),
                              ),
                            )
                          : GridView.builder(
                              padding: const EdgeInsets.all(20),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 20,
                                mainAxisSpacing: 20,
                                childAspectRatio: 1.2,
                              ),
                              itemCount: _siswa.length,
                              itemBuilder: (context, index) {
                                final data = _siswa[index];
                                final nama = (data['nama'] as String?) ?? 'Siswa';
                                final warna = _warna[index % _warna.length];
                                return _buildKartuSiswa(nama, warna);
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKartuSiswa(String nama, Color warna) {
    return GestureDetector(
      onTap: () {
        // Dialog konfirmasi saat siswa dipilih.
        showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              'Siap Bermain, $nama?',
              style: GoogleFonts.baloo2(fontWeight: FontWeight.bold),
            ),
            content: Text(
              'Kamu akan menulis aksara di layar Smart Board.',
              style: GoogleFonts.baloo2(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () {
                  // 1. Tutup dialog dulu
                  Navigator.pop(dialogContext);
                  // 2. Buka halaman Tulis Aksara dalam mode Smart Board:
                  //    langsung tulis di layar (tanpa kamera) dan
                  //    menampilkan nama siswa yang sedang giliran
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TulisAksaraPage(
                        modeSmartBoard: true,
                        namaSiswa: nama,
                      ),
                    ),
                  );
                },
                child: const Text('Mulai!'),
              ),
            ],
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: warna, width: 3),
          boxShadow: [
            BoxShadow(color: warna.withOpacity(0.3), offset: const Offset(0, 6)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: warna.withOpacity(0.2),
              child: Icon(Icons.face, size: 50, color: warna),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                nama,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _kBrown,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
