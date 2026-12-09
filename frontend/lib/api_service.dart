import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = "https://sulthankhansa-javanese-ai-service.hf.space";

  static Future<String> tanyaJawa(String pesan) async {
    try {
      // 1. Kirim pesan ke endpoint Gradio (api_name="tanya")
      final postResponse = await http
          .post(
            Uri.parse('$baseUrl/gradio_api/call/tanya'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              "data": [pesan]
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (postResponse.statusCode != 200) {
        return "Gagal terhubung ke server (Error ${postResponse.statusCode}).";
      }

      final postData = jsonDecode(postResponse.body);
      final String? eventId = postData['event_id']?.toString();
      if (eventId == null || eventId.isEmpty) {
        return "Gagal mendapatkan ID antrean dari server.";
      }

      // 2. Ambil hasil stream SSE dari Gradio
      final streamResponse = await http
          .get(
            Uri.parse('$baseUrl/gradio_api/call/tanya/$eventId'),
            headers: {'Accept': 'text/event-stream'},
          )
          .timeout(const Duration(seconds: 90));

      if (streamResponse.statusCode != 200) {
        return "Gagal mengambil jawaban server (Error ${streamResponse.statusCode}).";
      }

      String? currentEvent;
      for (final rawLine in streamResponse.body.split('\n')) {
        final line = rawLine.trim();
        if (line.startsWith('event: ')) {
          currentEvent = line.substring(7).trim();
        } else if (line.startsWith('data: ')) {
          if (currentEvent == 'error') {
            return "Server AI mengalami error saat memproses pesan.";
          }
          final jsonStr = line.substring(6);
          try {
            final parsed = jsonDecode(jsonStr);
            if (parsed is List && parsed.isNotEmpty) {
              return parsed[0]?.toString() ?? "Maaf, jawaban kosong.";
            }
          } catch (_) {
            // Abaikan baris yang bukan JSON array valid
          }
        }
      }

      return "Gagal membaca format balasan server.";
    } catch (e) {
      return "Kesalahan jaringan: $e";
    }
  }
}
