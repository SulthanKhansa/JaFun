import 'dart:convert';
import 'dart:io';

import 'package:aksara_ceria/services/aksara_preprocess.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('tensor pra-pemrosesan sesuai statistik referensi', () async {
    final data = jsonDecode(
      File('test/data/contoh_goresan.json').readAsStringSync(),
    ) as List<dynamic>;

    expect(data, isNotEmpty);

    for (final item in data.cast<Map<String, dynamic>>()) {
      final kata = item['kata'] as String;
      final goresanMentah = item['goresan'] as List<dynamic>;
      final goresan = goresanMentah
          .map(
            (garis) => (garis as List<dynamic>).map((titik) {
              final koordinat = titik as List<dynamic>;
              return Offset(
                (koordinat[0] as num).toDouble(),
                (koordinat[1] as num).toDouble(),
              );
            }).toList(),
          )
          .toList();

      final tensor = await renderGoresanKeTensor(
        goresan,
        tinggi: 64,
        lebar: 320,
      );

      expect(tensor.length, 64 * 320, reason: 'Ukuran tensor salah: $kata');
      expect(tensor.any((nilai) => nilai > 0), isTrue, reason: kata);

      var maks = 0.0;
      var jumlahTinta = 0;
      for (final nilai in tensor) {
        if (nilai > maks) maks = nilai;
        if (nilai > 0.5) jumlahTinta++;
      }

      expect(maks, closeTo(0.95, 0.01), reason: 'Nilai maks tensor: $kata');

      final stat = item['tensor_input_stat'] as Map<String, dynamic>;
      final acuan = (stat['jumlah_piksel_tinta>0.5'] as num).toInt();
      expect(
        jumlahTinta,
        closeTo(acuan, acuan * 0.15),
        reason: 'Jumlah piksel tinta untuk $kata: $jumlahTinta (acuan $acuan)',
      );
    }
  });
}
