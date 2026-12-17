// Port Dart dari referensi_aksara_ke_latin.py.
//
// Mengubah string aksara Jawa (Unicode) menjadi bacaan Latin. Ambiguitas
// aksara HA (bisa "h" atau pembawa vokal awal) diselesaikan dengan aturan
// bawaan, lalu semua kemungkinan disediakan lewat [kandidat].

import 'dart:math' as math;

class AksaraKeLatin {
  AksaraKeLatin._();

  // --- Karakter aksara Jawa yang dipakai ---
  static const String _ha = '\uA9B2'; // LETTER HA
  static const String _pangkon = '\uA9C0';
  static const String _cakra = '\uA9BF';
  static const String _pengkal = '\uA9BE';
  static const String _keret = '\uA9BD';
  static const String _cecakTelu = '\uA9B3';

  static const String _taling = '\uA9BA';
  static const String _tarung = '\uA9B4';

  static const Map<String, String> _dasar = {
    '\uA9B2': 'h', // HA
    '\uA9A4': 'n', // NA
    '\uA995': 'c', // CA
    '\uA9AB': 'r', // RA
    '\uA98F': 'k', // KA
    '\uA9A2': 'd', // DA
    '\uA9A0': 't', // TA
    '\uA9B1': 's', // SA
    '\uA9AE': 'w', // WA
    '\uA9AD': 'l', // LA
    '\uA9A5': 'p', // PA
    '\uA99D': 'dh', // DDA
    '\uA997': 'j', // JA
    '\uA9AA': 'y', // YA
    '\uA99A': 'ny', // NYA
    '\uA9A9': 'm', // MA
    '\uA992': 'g', // GA
    '\uA9A7': 'b', // BA
    '\uA99B': 'th', // TTA
    '\uA994': 'ng', // NGA
    // Murda dibaca sama dengan dasarnya.
    '\uA991': 'k', // KA MURDA
    '\uA993': 'g', // GA MURDA
    '\uA996': 'c', // CA MURDA
    '\uA998': 'ny', // NYA MURDA
    '\uA99F': 'n', // NA MURDA
    '\uA9A1': 't', // TA MURDA
    '\uA9A6': 'p', // PA MURDA
    '\uA9A8': 'b', // BA MURDA
    '\uA9AF': 's', // SA MURDA
    '\uA9AC': 'r', // RA AGUNG
  };

  static const Map<String, String> _swara = {
    '\uA984': 'a', // LETTER A
    '\uA986': 'i', // LETTER I
    '\uA987': 'i', // LETTER II
    '\uA988': 'u', // LETTER U
    '\uA98C': '\u00E9', // LETTER E
    '\uA98E': 'o', // LETTER O
  };

  static const Map<String, String> _vokal = {
    '\uA9B6': 'i', // WULU
    '\uA9B8': 'u', // SUKU
    '\uA9BA': '\u00E9', // TALING
    '\uA9BC': 'e', // PEPET
    '\uA9B4': '', // TARUNG
    '\uA9B7': 'i', // WULU MELIK
    '\uA9B9': 'u', // SUKU MENDUT
    '\uA9B5': '', // TOLONG
    '\uA9BB': 'i', // DIRGA MURE
  };

  static const Map<String, String> _final = {
    '\uA981': 'ng', // CECAK
    '\uA982': 'r', // LAYAR
    '\uA983': 'h', // WIGNYAN
    '\uA980': 'm', // PANYANGGA
  };

  static const Map<String, String> _rekan = {
    'p': 'f',
    'j': 'z',
    'k': 'kh',
    's': 'sy',
    'g': 'gh',
    'd': 'dz',
  };

  /// Membaca seluruh string. Tiap kata dipisah spasi dan dibaca dengan
  /// kandidat utamanya (aturan bawaan).
  static String bacaUtama(String aksara) {
    final bagian = aksara.trim().split(RegExp(r'\s+'));
    if (bagian.length == 1 && bagian.first.isEmpty) return '';
    return bagian
        .where((kata) => kata.isNotEmpty)
        .map((kata) => kandidat(kata).first)
        .join(' ');
  }

  /// Semua kemungkinan bacaan untuk satu kata, urut dari yang paling sesuai
  /// aturan umum (HA di awal kata = vokal, HA di tengah = huruf h).
  static List<String> kandidat(String aksara) {
    final posisi = _posisiHa(aksara);
    final jumlah = posisi.length;
    final bawaan = [for (final p in posisi) p == 0];
    final variasi = math.min(jumlah, 5);

    // Python memakai sort stabil berdasarkan jumlah perbedaan. Di Dart,
    // kelompokkan dulu per jumlah perbedaan agar urutan tetap sama.
    final kelompok = List.generate(variasi + 1, (_) => <String>[]);

    void rekam(int indeks, List<bool> pilihan) {
      if (indeks == variasi) {
        final lengkap = <bool>[...pilihan, ...bawaan.sublist(variasi)];
        var selisih = 0;
        for (var i = 0; i < lengkap.length; i++) {
          if (lengkap[i] != bawaan[i]) selisih++;
        }
        kelompok[selisih].add(_bacakan(aksara, lengkap));
        return;
      }
      pilihan.add(true);
      rekam(indeks + 1, pilihan);
      pilihan.removeLast();
      pilihan.add(false);
      rekam(indeks + 1, pilihan);
      pilihan.removeLast();
    }

    rekam(0, <bool>[]);

    final dilihat = <String>{};
    final hasil = <String>[];
    for (final grup in kelompok) {
      for (final teks in grup) {
        if (dilihat.add(teks)) hasil.add(teks);
      }
    }
    return hasil;
  }

  /// Kunci pencarian kamus: huruf kecil, tanpa spasi/tanda hubung, dan
  /// é/è disamakan.
  static String kunci(String kata) {
    return kata
        .toLowerCase()
        .replaceAll('\u00E8', '\u00E9')
        .replaceAll('\u00EA', 'e')
        .replaceAll(' ', '')
        .replaceAll('-', '');
  }

  static String _bacakan(String aksara, List<bool> haSebagaiVokal) {
    final pilihan = List<bool>.from(haSebagaiVokal);
    final hasil = StringBuffer();
    var i = 0;
    while (i < aksara.length) {
      final unit = _unit(aksara, i, pilihan);
      if (unit == null) {
        i++; // karakter tak dikenal dilewati
        continue;
      }
      hasil.write(unit.$1);
      i = unit.$2;
    }
    return hasil.toString();
  }

  static (String, int)? _unit(
    String aksara,
    int awal,
    List<bool> haSebagaiVokal,
  ) {
    final n = aksara.length;
    final ch = aksara[awal];

    final swara = _swara[ch];
    if (swara != null) {
      final hasil = StringBuffer(swara);
      var i = awal + 1;
      while (i < n && _final.containsKey(aksara[i])) {
        hasil.write(_final[aksara[i]]);
        i++;
      }
      return (hasil.toString(), i);
    }

    if (!_dasar.containsKey(ch)) return null;

    final kons = <String>[];
    final haIdx = <bool>[];
    void tambah(String c) {
      kons.add(_dasar[c]!);
      haIdx.add(c == _ha);
    }

    tambah(ch);
    var i = awal + 1;

    if (i < n && aksara[i] == _cecakTelu) {
      final k = kons.last;
      kons[kons.length - 1] = _rekan[k] ?? k;
      haIdx[haIdx.length - 1] = false;
      i++;
    }

    while (i + 1 < n &&
        aksara[i] == _pangkon &&
        _dasar.containsKey(aksara[i + 1])) {
      tambah(aksara[i + 1]);
      i += 2;
    }

    // Pangkon di akhir (tanpa konsonan berikutnya) = konsonan mati.
    if (i < n && aksara[i] == _pangkon) {
      i++;
      final depan = kons.sublist(0, kons.length - 1).join();
      final mati = kons.last;
      return ('$depan$mati', i);
    }

    // Tanda r / y / rê.
    var sisip = '';
    while (i < n &&
        (aksara[i] == _cakra || aksara[i] == _pengkal || aksara[i] == _keret)) {
      if (aksara[i] == _cakra) {
        sisip += 'r';
      } else if (aksara[i] == _pengkal) {
        sisip += 'y';
      } else {
        sisip += 're';
      }
      i++;
    }

    // Sandhangan vokal.
    var taling = false;
    var tarung = false;
    var vok = '';
    while (i < n && _vokal.containsKey(aksara[i])) {
      if (aksara[i] == _taling) {
        taling = true;
      } else if (aksara[i] == _tarung) {
        tarung = true;
      } else {
        final v = _vokal[aksara[i]]!;
        if (v.isNotEmpty) vok = v;
      }
      i++;
    }

    String vokal;
    if (taling && tarung) {
      vokal = 'o';
    } else if (taling) {
      vokal = '\u00E9';
    } else if (vok.isNotEmpty) {
      vokal = vok;
    } else {
      vokal = 'a';
    }

    if (sisip == 're') {
      sisip = 'r';
      if (vokal == 'a') vokal = 'e';
    }

    final finalBuffer = StringBuffer();
    while (i < n && _final.containsKey(aksara[i])) {
      finalBuffer.write(_final[aksara[i]]);
      i++;
    }
    final penutup = finalBuffer.toString();

    final depan = kons.sublist(0, kons.length - 1).join();
    if (haIdx.last &&
        kons.length == 1 &&
        sisip.isEmpty &&
        haSebagaiVokal.isNotEmpty) {
      if (haSebagaiVokal.removeAt(0)) {
        return ('$depan$vokal$penutup', i);
      }
    }

    return ('$depan${kons.last}$sisip$vokal$penutup', i);
  }

  static List<int> _posisiHa(String aksara) {
    final hasil = <int>[];
    for (var i = 0; i < aksara.length; i++) {
      if (aksara[i] != _ha) continue;
      if ((i > 0 && aksara[i - 1] == _pangkon) ||
          (i + 1 < aksara.length && aksara[i + 1] == _pangkon)) {
        continue;
      }
      if (i + 1 < aksara.length && aksara[i + 1] == _cecakTelu) {
        continue;
      }
      hasil.add(i);
    }
    return hasil;
  }
}
