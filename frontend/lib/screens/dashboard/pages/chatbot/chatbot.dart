import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';

class ChatbotScreen extends StatefulWidget {
  final VoidCallback? onBackToBeranda;

  const ChatbotScreen({super.key, this.onBackToBeranda});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, String>> _messages = [
    {
      "sender": "bot",
      "text": "Halo! Aku Guru Basa Jawa. Mau tanya arti kata apa hari ini?",
    }
  ];
  bool _isLoading = false;
  bool _memuatRiwayat = true;

  @override
  void initState() {
    super.initState();
    _muatRiwayat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _muatRiwayat() async {
    try {
      final riwayat = await JafunApi.riwayatChatbot();
      if (!mounted) return;
      if (riwayat.isNotEmpty) {
        _messages
          ..clear()
          ..addAll(
            riwayat.map((item) {
              final pesan = (item as Map).cast<String, dynamic>();
              return {
                "sender": pesan['role'] == 'USER' ? 'user' : 'bot',
                "text": (pesan['pesan'] as String?) ?? '',
              };
            }),
          );
      }
    } on ApiException {
      // Riwayat opsional; mulai dengan sapaan bawaan.
    } finally {
      if (mounted) setState(() => _memuatRiwayat = false);
    }
  }

  Future<void> _hapusRiwayat() async {
    try {
      await JafunApi.hapusRiwayatChatbot();
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..add({
            "sender": "bot",
            "text": "Riwayat sudah dihapus. Mau tanya apa lagi?",
          });
      });
    } on ApiException catch (error) {
      _pesan(error.message);
    }
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), backgroundColor: const Color(0xFFD1604A)),
    );
  }

  void _kirimPesan() async {
    if (_controller.text.trim().isEmpty || _isLoading) return;

    String pesanUser = _controller.text.trim();
    setState(() {
      _messages.add({"sender": "user", "text": pesanUser});
      _controller.clear();
      _isLoading = true;
    });

    String balasanBot;
    try {
      final data = await JafunApi.tanyaChatbot(pesanUser);
      balasanBot =
          (data['jawaban'] as String?) ?? 'Maaf, jawaban tidak tersedia.';
    } on ApiException catch (error) {
      balasanBot = error.message;
    }

    if (!mounted) return;
    setState(() {
      _messages.add({"sender": "bot", "text": balasanBot});
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (widget.onBackToBeranda != null) {
              widget.onBackToBeranda!();
            } else {
              Navigator.maybePop(context);
            }
          },
        ),
        title: Text('Tanya Guru Jawa', style: GoogleFonts.baloo2(fontWeight: FontWeight.w800)),
        backgroundColor: const Color(0xFFE08A00),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Hapus riwayat',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: _hapusRiwayat,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _memuatRiwayat
                ? const Center(child: CircularProgressIndicator(color: Color(0xFFE08A00)))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      bool isUser = msg["sender"] == "user";
                      return Align(
                        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isUser ? const Color(0xFFFFB400) : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade300),
                            boxShadow: const [
                              BoxShadow(color: Colors.black12, offset: Offset(0, 2), blurRadius: 4)
                            ],
                          ),
                          child: Text(
                            msg["text"]!,
                            style: GoogleFonts.baloo2(
                              fontSize: 16,
                              color: isUser ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(color: Color(0xFFE08A00)),
            ),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: 'Ketik pertanyaan...',
                        hintStyle: GoogleFonts.baloo2(),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        filled: true,
                        fillColor: const Color(0xFFFFF8E8),
                      ),
                      onSubmitted: (_) => _kirimPesan(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: const Color(0xFFE08A00),
                    radius: 24,
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded, color: Colors.white),
                      onPressed: _kirimPesan,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
