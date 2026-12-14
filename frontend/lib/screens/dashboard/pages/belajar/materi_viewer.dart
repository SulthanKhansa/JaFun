import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kKrem = Color(0xFFFFF3D6);

class MateriViewerScreen extends StatefulWidget {
  const MateriViewerScreen({
    super.key,
    required this.id,
    required this.judul,
  });

  final int id;
  final String judul;

  @override
  State<MateriViewerScreen> createState() => _MateriViewerScreenState();
}

class _MateriViewerScreenState extends State<MateriViewerScreen> {
  Uint8List? _bytes;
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
      final bytes = await JafunApi.unduhMateri(widget.id);
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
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
      backgroundColor: _kKrem,
      appBar: AppBar(
        backgroundColor: _kKrem,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _kBrown),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.judul,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.baloo2(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: _kBrown,
          ),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: _kOrange),
            const SizedBox(height: 14),
            Text(
              'Mengunduh modul...',
              style: GoogleFonts.baloo2(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _kBrown,
              ),
            ),
          ],
        ),
      );
    }

    if (_error != null || _bytes == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.picture_as_pdf_rounded,
                size: 48,
                color: Color(0xFFD1604A),
              ),
              const SizedBox(height: 12),
              Text(
                _error ?? 'Modul tidak bisa dibuka.',
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(fontSize: 14, color: _kBrown),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _load,
                style: FilledButton.styleFrom(backgroundColor: _kOrange),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return PdfViewer.data(
      _bytes!,
      sourceName: '${widget.judul}.pdf',
    );
  }
}
