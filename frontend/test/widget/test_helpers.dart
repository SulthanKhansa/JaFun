import 'package:aksara_ceria/services/aksara_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pembaca aksara palsu untuk widget test: tidak memuat model LiteRT.
class FakePembacaAksara implements PembacaAksara {
  FakePembacaAksara({
    this.hasil = const HasilAksara(aksara: '', keyakinan: 0),
  });

  HasilAksara hasil;
  int jumlahBaca = 0;
  List<List<Offset>>? goresanTerakhir;

  @override
  Future<HasilAksara> baca(List<List<Offset>> goresan) async {
    jumlahBaca++;
    goresanTerakhir = goresan;
    return hasil;
  }

  @override
  Future<HasilAksara> bacaFoto(
    String path, {
    Rect crop = const Rect.fromLTWH(0, 0, 1, 1),
  }) async {
    throw UnimplementedError('bacaFoto tidak dipakai di widget test mode tulis.');
  }
}

/// Setelan umum widget test: tanpa sesi tersimpan dan tanpa unduh font.
void siapkanWidgetTest() {
  SharedPreferences.setMockInitialValues({});
  GoogleFonts.config.allowRuntimeFetching = false;
}

/// Pasang halaman uji pada ukuran layar yang cukup tinggi agar tidak overflow.
Future<void> pumpLayar(
  WidgetTester tester,
  Widget home, {
  Size ukuran = const Size(700, 1000),
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump();
}
