import 'services/jafun_api.dart';
import 'services/api_client.dart';

class ApiService {
  /// Chatbot sekarang lewat backend JaFun, bukan langsung ke HF Space.
  static Future<String> tanyaJawa(String pesan) async {
    try {
      final data = await JafunApi.tanyaChatbot(pesan);
      return (data['jawaban'] as String?) ??
          'Maaf, jawaban tidak tersedia saat ini.';
    } on ApiException catch (error) {
      return error.message;
    }
  }
}
