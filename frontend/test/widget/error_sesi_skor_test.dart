import 'dart:convert';

import 'package:aksara_ceria/app_navigator.dart';
import 'package:aksara_ceria/screens/auth/login/userlogin.dart';
import 'package:aksara_ceria/screens/dashboard/pages/chatbot/chatbot.dart';
import 'package:aksara_ceria/screens/dashboard/pages/game/game_data.dart';
import 'package:aksara_ceria/screens/dashboard/pages/game/tulisaksara.dart';
import 'package:aksara_ceria/services/aksara_model.dart';
import 'package:aksara_ceria/services/api_client.dart';
import 'package:aksara_ceria/services/google_auth.dart';
import 'package:aksara_ceria/services/jafun_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'test_helpers.dart';

class _FakeGoogleAuth implements GoogleAuthGateway {
  int jumlahKeluar = 0;

  @override
  bool get terkonfigurasi => true;

  @override
  Future<String?> ambilIdToken() async => 'id-token-palsu';

  @override
  Future<void> keluar() async {
    jumlahKeluar++;
  }
}

const _setTes = SetGame(
  id: 'set-tes',
  judul: 'Set Tes',
  kartu: [KartuGame(depan: '?', belakang: 'ka')],
);

Finder get _kanvas => find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is DrawingPainter,
);

Future<void> _gambarGoresan(WidgetTester tester) async {
  final rect = tester.getRect(_kanvas);
  final gesture = await tester.startGesture(rect.center - const Offset(40, 20));
  for (var i = 0; i < 10; i++) {
    await gesture.moveBy(const Offset(8, 5));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
  await tester.pump();
}

http.Response _json(int status, Map<String, dynamic> body) =>
    http.Response(jsonEncode(body), status, headers: {
      'content-type': 'application/json; charset=utf-8',
    });

void main() {
  late _FakeGoogleAuth google;

  setUp(() async {
    siapkanWidgetTest();
    await ApiClient.clearSession();
    ApiClient.penanganSesiBerakhir = null;
    ApiClient.klienHttp = http.Client();
    google = _FakeGoogleAuth();
    ApiClient.googleAuth = google;
  });

  tearDown(() async {
    ApiClient.penanganSesiBerakhir = null;
    ApiClient.klienHttp = http.Client();
    ApiClient.googleAuth = googleAuthBawaan;
    await ApiClient.clearSession();
  });

  testWidgets(
    '401 pada permintaan berlogin membersihkan sesi, keluar Google, '
    'kembali ke login sesuai peran, dan menampilkan pesan server',
    (tester) async {
      const pesan = 'Sesi sudah berakhir. Silakan masuk kembali.';
      await ApiClient.saveSession('token-siswa', {
        'id': 'siswa-1',
        'nama': 'Siswa',
        'email': 'siswa@contoh.com',
        'role': 'SISWA',
      });
      ApiClient.klienHttp = MockClient((request) async {
        return _json(401, {'statusCode': 401, 'message': pesan});
      });
      pasangPenanganSesiBerakhir();

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: appNavigatorKey,
          scaffoldMessengerKey: appMessengerKey,
          home: const Scaffold(body: Center(child: Text('Beranda Utama'))),
        ),
      );

      Object? tertangkap;
      try {
        await JafunApi.profil();
      } catch (error) {
        tertangkap = error;
      }

      expect(tertangkap, isA<ApiException>());
      expect((tertangkap! as ApiException).statusCode, 401);
      expect(ApiClient.isLoggedIn, isFalse);
      expect(ApiClient.token, isNull);
      expect(ApiClient.user, isNull);
      expect(google.jumlahKeluar, 1);

      await tester.pumpAndSettle();
      expect(find.byType(UserLoginScreen), findsOneWidget);
      expect(find.text(pesan), findsOneWidget);
    },
  );

  testWidgets('401 pada endpoint login tidak membersihkan sesi yang ada', (
    tester,
  ) async {
    const pesan = 'Email atau kata sandi salah.';
    await ApiClient.saveSession('token-lama', {
      'id': 'siswa-1',
      'nama': 'Siswa',
      'email': 'siswa@contoh.com',
      'role': 'SISWA',
    });
    ApiClient.klienHttp = MockClient((request) async {
      return _json(401, {'statusCode': 401, 'message': pesan});
    });
    pasangPenanganSesiBerakhir();

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: appNavigatorKey,
        scaffoldMessengerKey: appMessengerKey,
        home: const Scaffold(body: Center(child: Text('Beranda Utama'))),
      ),
    );

    Object? tertangkap;
    try {
      await JafunApi.loginSiswa('siswa@contoh.com', 'salah');
    } catch (error) {
      tertangkap = error;
    }

    expect(tertangkap, isA<ApiException>());
    expect((tertangkap! as ApiException).statusCode, 401);
    expect((tertangkap as ApiException).message, pesan);
    expect(ApiClient.isLoggedIn, isTrue);
    expect(ApiClient.token, 'token-lama');
    expect(google.jumlahKeluar, 0);
    expect(find.text('Beranda Utama'), findsOneWidget);
  });

  testWidgets(
    'chatbot 429 tampil sebagai balasan sistem dan tombol kirim nonaktif '
    'tanpa pengulangan otomatis',
    (tester) async {
      const pesan = 'Terlalu banyak permintaan. Coba lagi beberapa saat lagi.';
      var jumlahTanya = 0;
      ApiClient.klienHttp = MockClient((request) async {
        if (request.url.path == '/chatbot/riwayat') {
          return _json(200, {'pesan': []});
        }
        if (request.url.path == '/chatbot/tanya') {
          jumlahTanya++;
          return _json(429, {'statusCode': 429, 'message': pesan});
        }
        return _json(404, {'message': 'Tidak ditemukan'});
      });

      await pumpLayar(tester, const ChatbotScreen());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Apa arti aksara?');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump();

      expect(jumlahTanya, 1);
      expect(find.text(pesan), findsOneWidget);

      final tombolKirim = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Icons.send_rounded),
          matching: find.byType(IconButton),
        ),
      );
      expect(tombolKirim.onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'Coba lagi');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(jumlahTanya, 1, reason: 'tidak boleh ada retry otomatis');

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'tulis aksara: kirimSkor 400 ditangani tanpa lempar dan tanpa janji '
    'poin bertambah',
    (tester) async {
      const pesan = 'Durasi permainan terlalu singkat untuk skor tersebut.';
      var jumlahKirim = 0;
      ApiClient.klienHttp = MockClient((request) async {
        if (request.url.path == '/game/score') {
          jumlahKirim++;
          return _json(400, {'statusCode': 400, 'message': pesan});
        }
        return _json(404, {'message': 'Tidak ditemukan'});
      });
      final pembaca = FakePembacaAksara(
        hasil: const HasilAksara(aksara: '\uA98F', keyakinan: 0.9),
      );

      await pumpLayar(
        tester,
        TulisAksaraPage(set: _setTes, pembaca: pembaca),
        ukuran: const Size(500, 1100),
      );
      await tester.tap(find.text('Mode Tulis'));
      await tester.pump();
      await _gambarGoresan(tester);
      await tester.tap(find.text('Koreksi Tulisan'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(jumlahKirim, 1);
      expect(tester.takeException(), isNull);
      expect(find.text(pesan), findsOneWidget);
      expect(find.textContaining('+15'), findsNothing);
      expect(find.textContaining('Total poin'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    },
  );

  testWidgets(
    'tulis aksara: sukses menampilkan total poin dari server tanpa "+15"',
    (tester) async {
      ApiClient.klienHttp = MockClient((request) async {
        if (request.url.path == '/game/score') {
          return _json(200, {
            'id': 'skor-1',
            'game': 'TULIS_AKSARA',
            'score': 15,
            'durationSec': 30,
            'rekorBaru': false,
            'terbaik': 15,
            'totalPoin': 130,
          });
        }
        return _json(404, {'message': 'Tidak ditemukan'});
      });
      final pembaca = FakePembacaAksara(
        hasil: const HasilAksara(aksara: '\uA98F', keyakinan: 0.9),
      );

      await pumpLayar(
        tester,
        TulisAksaraPage(set: _setTes, pembaca: pembaca),
        ukuran: const Size(500, 1100),
      );
      await tester.tap(find.text('Mode Tulis'));
      await tester.pump();
      await _gambarGoresan(tester);
      await tester.tap(find.text('Koreksi Tulisan'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Benar! Total poin: 130'), findsOneWidget);
      expect(find.textContaining('+15'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    },
  );
}
