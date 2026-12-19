import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import 'kelas_detail.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kBlue = Color(0xFF1E78D0);
const _kGreen = Color(0xFF6BCB77);

class KelasPage extends StatefulWidget {
  const KelasPage({super.key});

  @override
  State<KelasPage> createState() => _KelasPageState();
}

class _KelasPageState extends State<KelasPage> {
  Map<String, dynamic>? _profil;
  bool _memuat = true;
  bool _menggabung = false;
  String? _error;
  final TextEditingController _kodeKelas = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _kodeKelas.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _memuat = true;
        _error = null;
      });
    }
    try {
      final data = await JafunApi.profil();
      if (!mounted) return;
      setState(() {
        _profil = data;
        _memuat = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _memuat = false;
      });
    }
  }

  List<Map<String, dynamic>> get _kelasDiikuti {
    final data = _profil?['kelasDiikuti'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((item) => item.cast<String, dynamic>())
          .toList();
    }
    final aktif = _profil?['kelasAktif'];
    if (aktif is Map) {
      return [aktif.cast<String, dynamic>()];
    }
    return const [];
  }

  Future<void> _gabungKelas() async {
    if (_menggabung) return;
    final kode = _kodeKelas.text.trim().toUpperCase();
    if (kode.length != 6) {
      _pesan('Kode kelas harus 6 karakter.');
      return;
    }
    setState(() => _menggabung = true);
    try {
      final data = await JafunApi.gabungKelas(kode);
      if (!mounted) return;
      _kodeKelas.clear();
      setState(() => _menggabung = false);
      await _load();
      _pesan((data['pesan'] as String?) ?? 'Berhasil bergabung ke kelas!');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _menggabung = false);
      _pesan(error.message);
    }
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  void _bukaKelas(Map<String, dynamic> kelas) {
    final id = kelas['id'] as String?;
    if (id == null || id.isEmpty) {
      _pesan('Kelas tidak ditemukan. Tarik ke bawah untuk memuat ulang.');
      return;
    }
    final namaKelas =
        (kelas['nama'] as String?) ?? (_profil?['kelas'] as String?) ?? '-';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => KelasDetailScreen(
          kelasId: id,
          namaKelas: namaKelas,
          namaGuru: kelas['namaGuru'] as String?,
          kode: kelas['kode'] as String?,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE3A3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      color: _kOrange,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kelas',
                          style: GoogleFonts.baloo2(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                            color: _kBrown,
                          ),
                        ),
                        Text(
                          'Kelas guru yang kamu ikuti',
                          style: GoogleFonts.baloo2(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (_memuat)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(
                    child: CircularProgressIndicator(color: _kOrange),
                  ),
                )
              else if (_error != null)
                _buildInfoCard(
                  '$_error\nTarik ke bawah untuk mencoba lagi.',
                  warna: const Color(0xFFD1604A),
                )
              else ...[
                if (_kelasDiikuti.isEmpty)
                  _buildInfoCard(
                    'Kamu belum tergabung di kelas guru mana pun. '
                    'Masukkan kode kelas dari gurumu di bawah ini.',
                    warna: _kOrange,
                  )
                else
                  ..._kelasDiikuti.map(_buildKartuKelas),
                const SizedBox(height: 16),
                _buildGabungKelas(adaKelasLama: _kelasDiikuti.isNotEmpty),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKartuKelas(Map<String, dynamic> kelas) {
    final namaKelas =
        (kelas['nama'] as String?) ?? (_profil?['kelas'] as String?) ?? '-';
    final namaGuru = (kelas['namaGuru'] as String?) ?? 'Guru';
    final kode = (kelas['kode'] as String?) ?? '-';
    final sekolah = kelas['sekolahGuru'] as String?;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5FF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF9CC4F0), width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0xFFBFE0FF), offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.school_rounded, color: _kBlue, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Kelas $namaKelas',
                  style: GoogleFonts.baloo2(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: _kBrown,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Guru $namaGuru'
            '${sekolah != null && sekolah.isNotEmpty ? ' • $sekolah' : ''}',
            style: GoogleFonts.baloo2(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.key_rounded, color: _kOrange, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Kode kelas: ',
                  style: GoogleFonts.baloo2(fontSize: 14, color: _kBrown),
                ),
                Text(
                  kode,
                  style: GoogleFonts.baloo2(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: _kOrange,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _bukaKelas(kelas),
              icon: const Icon(Icons.login_rounded, size: 22),
              label: Text(
                'Masuk Kelas',
                style: GoogleFonts.baloo2(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kBlue,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(50),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGabungKelas({required bool adaKelasLama}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFCF8A), width: 3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.group_add_rounded, color: _kOrange, size: 26),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  adaKelasLama ? 'Tambah kelas lain' : 'Gabung kelas guru',
                  style: GoogleFonts.baloo2(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _kBrown,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Masukkan kode 6 karakter dari gurumu. Kamu bisa bergabung '
            'ke lebih dari satu kelas.',
            style: GoogleFonts.baloo2(
              fontSize: 14,
              height: 1.3,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _kodeKelas,
            enabled: !_menggabung,
            maxLength: 6,
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (_) => _gabungKelas(),
            decoration: InputDecoration(
              hintText: 'Contoh: AKS45T',
              counterText: '',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: Color(0xFFFFD966),
                  width: 2.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _menggabung ? null : _gabungKelas,
              icon: const Icon(Icons.login_rounded),
              label: Text(
                _menggabung ? 'Menghubungkan...' : 'Gabung',
                style: GoogleFonts.baloo2(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kGreen,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String teks, {required Color warna}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: warna.withValues(alpha: 0.4), width: 3),
      ),
      child: Text(
        teks,
        textAlign: TextAlign.center,
        style: GoogleFonts.baloo2(fontSize: 15, color: _kBrown),
      ),
    );
  }
}
