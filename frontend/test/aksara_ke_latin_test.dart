import 'dart:convert';
import 'dart:io';

import 'package:aksara_ceria/services/aksara_ke_latin.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bacaUtama dan kandidat sesuai referensi Python', () {
    final data = jsonDecode(
      File('test/data/uji_aksara_ke_latin.json').readAsStringSync(),
    ) as List<dynamic>;

    expect(data, isNotEmpty);

    for (final item in data.cast<Map<String, dynamic>>()) {
      final aksara = item['aksara'] as String;
      final utama = item['latin_bacaan_utama'] as String;
      final semua = (item['semua_kandidat'] as List<dynamic>).cast<String>();

      final hasilUtama = AksaraKeLatin.bacaUtama(aksara);
      final kandidat = AksaraKeLatin.kandidat(aksara);

      expect(
        hasilUtama,
        utama,
        reason: 'Bacaan utama salah untuk aksara $aksara',
      );
      expect(
        kandidat,
        contains(hasilUtama),
        reason: 'Kandidat tidak memuat bacaan utama untuk $aksara',
      );
      for (final k in semua) {
        expect(
          kandidat,
          contains(k),
          reason: 'Kandidat $k tidak ditemukan untuk $aksara',
        );
      }
    }
  });

  test('aturan HA: awal kata vokal, tengah kata h', () {
    // ꦲꦫꦺꦥ꧀: HA di awal = vokal -> arép, kandidat lain harép.
    final arep = '\uA9B2\uA9AB\uA9BA\uA9A5\uA9C0';
    expect(AksaraKeLatin.bacaUtama(arep), 'ar\u00E9p');
    expect(AksaraKeLatin.kandidat(arep), contains('har\u00E9p'));

    // ꦭꦸꦲꦸꦂ = luhur (HA di tengah = h).
    expect(AksaraKeLatin.bacaUtama('\uA9AD\uA9B8\uA9B2\uA9B8\uA982'), 'luhur');
  });
}
