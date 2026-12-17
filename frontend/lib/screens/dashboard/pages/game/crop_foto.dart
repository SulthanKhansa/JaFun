// Layar potong foto sederhana: pengguna menggeser kotak untuk membingkai
// satu kata aksara sebelum diproses model.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CropFotoPage extends StatefulWidget {
  final String path;
  final int lebar;
  final int tinggi;
  final Rect? initialCrop;

  const CropFotoPage({
    super.key,
    required this.path,
    required this.lebar,
    required this.tinggi,
    this.initialCrop,
  });

  @override
  State<CropFotoPage> createState() => _CropFotoPageState();
}

class _CropFotoPageState extends State<CropFotoPage> {
  static const double _ukuranMin = 0.08;

  late Rect _crop;
  Size _ukuranKotak = Size.zero;
  int _mode = 0; // 1 TL, 2 TR, 3 BL, 4 BR, 5 geser

  @override
  void initState() {
    super.initState();
    final awal = widget.initialCrop;
    if (awal != null && awal.width > 0 && awal.height > 0) {
      _crop = Rect.fromLTRB(
        awal.left.clamp(0.0, 1.0),
        awal.top.clamp(0.0, 1.0),
        awal.right.clamp(0.0, 1.0),
        awal.bottom.clamp(0.0, 1.0),
      );
    } else {
      _crop = const Rect.fromLTRB(0.03, 0.03, 0.97, 0.97);
    }
  }

  Offset _kePiksel(Offset ternormalisasi) {
    return Offset(
      ternormalisasi.dx * _ukuranKotak.width,
      ternormalisasi.dy * _ukuranKotak.height,
    );
  }

  void _onPanStart(DragStartDetails details) {
    if (_ukuranKotak.isEmpty) return;
    final p = details.localPosition;
    final tl = _kePiksel(_crop.topLeft);
    final tr = _kePiksel(_crop.topRight);
    final bl = _kePiksel(_crop.bottomLeft);
    final br = _kePiksel(_crop.bottomRight);
    const radius = 34.0;
    double jarak(Offset a, Offset b) => (a - b).distance;
    if (jarak(p, tl) <= radius) {
      _mode = 1;
    } else if (jarak(p, tr) <= radius) {
      _mode = 2;
    } else if (jarak(p, bl) <= radius) {
      _mode = 3;
    } else if (jarak(p, br) <= radius) {
      _mode = 4;
    } else {
      final r = Rect.fromLTRB(tl.dx, tl.dy, br.dx, br.dy);
      _mode = r.contains(p) ? 5 : 0;
    }
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_mode == 0 || _ukuranKotak.isEmpty) return;
    final dx = details.delta.dx / _ukuranKotak.width;
    final dy = details.delta.dy / _ukuranKotak.height;
    var l = _crop.left;
    var t = _crop.top;
    var r = _crop.right;
    var b = _crop.bottom;

    if (_mode == 5) {
      final lBaru = (l + dx).clamp(0.0, 1.0 - _crop.width);
      final tBaru = (t + dy).clamp(0.0, 1.0 - _crop.height);
      setState(() {
        _crop = Rect.fromLTWH(lBaru, tBaru, _crop.width, _crop.height);
      });
      return;
    }

    switch (_mode) {
      case 1:
        l = (l + dx).clamp(0.0, r - _ukuranMin);
        t = (t + dy).clamp(0.0, b - _ukuranMin);
        break;
      case 2:
        r = (r + dx).clamp(l + _ukuranMin, 1.0);
        t = (t + dy).clamp(0.0, b - _ukuranMin);
        break;
      case 3:
        l = (l + dx).clamp(0.0, r - _ukuranMin);
        b = (b + dy).clamp(t + _ukuranMin, 1.0);
        break;
      case 4:
        r = (r + dx).clamp(l + _ukuranMin, 1.0);
        b = (b + dy).clamp(t + _ukuranMin, 1.0);
        break;
    }
    setState(() => _crop = Rect.fromLTRB(l, t, r, b));
  }

  @override
  Widget build(BuildContext context) {
    final rasio = widget.lebar / widget.tinggi;
    return Scaffold(
      backgroundColor: const Color(0xFF2B2118),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2B2118),
        foregroundColor: Colors.white,
        title: const Text('Potong Foto'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'Geser kotak untuk membingkai satu kata/aksara saja. '
                'Tulis tebal di kertas putih, foto dari atas, cahaya merata.',
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.2,
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxW = constraints.maxWidth - 32;
                  final maxH = constraints.maxHeight - 16;
                  var w = maxW;
                  var h = w / rasio;
                  if (h > maxH) {
                    h = maxH;
                    w = h * rasio;
                  }
                  return Center(
                    child: SizedBox(
                      width: w,
                      height: h,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: LayoutBuilder(
                          builder: (context, box) {
                            _ukuranKotak = Size(box.maxWidth, box.maxHeight);
                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: _onPanStart,
                              onPanUpdate: _onPanUpdate,
                              onPanEnd: (_) => _mode = 0,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.file(
                                    File(widget.path),
                                    fit: BoxFit.fill,
                                    gaplessPlayback: true,
                                  ),
                                  CustomPaint(painter: _CropPainter(_crop)),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, _crop),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFE08A00),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: const Text(
                        'Pakai Foto',
                        style: TextStyle(fontWeight: FontWeight.w800),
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
}

class _CropPainter extends CustomPainter {
  final Rect crop;

  _CropPainter(this.crop);

  @override
  void paint(Canvas canvas, Size size) {
    final kotak = Rect.fromLTRB(
      crop.left * size.width,
      crop.top * size.height,
      crop.right * size.width,
      crop.bottom * size.height,
    );
    final luar = Path()
      ..addRect(Offset.zero & size)
      ..addRect(kotak)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(luar, Paint()..color = Colors.black.withValues(alpha: 0.5));

    final garis = Paint()
      ..color = const Color(0xFFFFC857)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawRect(kotak, garis);

    final titik = Paint()..color = const Color(0xFFFFC857);
    for (final p in [
      kotak.topLeft,
      kotak.topRight,
      kotak.bottomLeft,
      kotak.bottomRight,
    ]) {
      canvas.drawCircle(p, 11, titik);
      canvas.drawCircle(
        p,
        11,
        Paint()
          ..color = const Color(0xFF2B2118)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CropPainter oldDelegate) =>
      oldDelegate.crop != crop;
}
