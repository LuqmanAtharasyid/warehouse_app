import 'package:flutter/foundation.dart';
import '../models/ai_message_model.dart';
import '../models/barang_model.dart';
import '../models/transaksi_model.dart';
import '../services/ai_service.dart';

class AIProvider extends ChangeNotifier {
  final List<AIMessageModel> _messages = [];
  bool _isLoading = false;

  List<AIMessageModel> get messages => _messages;
  bool get isLoading => _isLoading;

  AIProvider() {
    _initWelcomeMessage();
  }

  void _initWelcomeMessage() {
    _messages.add(
      AIMessageModel(
        id: 'msg-welcome',
        text: 'Halo! Saya Asisten AI Gudang. Saya dapat membantu Anda menganalisis kondisi stok barang, lokasi penyimpanan rak, dan riwayat transaksi mutasi gudang secara instan.\n\nSilakan pilih salah satu pertanyaan rekomendasi di bawah atau ketik pertanyaan Anda sendiri.',
        isUser: false,
        timestamp: DateTime.now(),
      ),
    );
  }

  final List<String> samplePrompts = [
    'Barang apa yang stoknya di bawah minimum?',
    'Ringkas kondisi gudang hari ini.',
    'Berapa stok Keyboard saat ini?',
    'Barang apa yang paling banyak keluar?',
  ];

  Future<void> sendMessage(
    String userText, {
    List<BarangModel>? currentItems,
    List<TransaksiModel>? recentTransactions,
  }) async {
    final prompt = userText.trim();
    if (prompt.isEmpty) return;

    // Add user message
    _messages.add(
      AIMessageModel(
        id: 'user-${DateTime.now().millisecondsSinceEpoch}',
        text: prompt,
        isUser: true,
        timestamp: DateTime.now(),
      ),
    );

    _isLoading = true;
    notifyListeners();

    try {
      final answer = await AIService.askWarehouseAI(
        prompt: prompt,
        currentItems: currentItems,
        recentTransactions: recentTransactions,
      );

      _messages.add(
        AIMessageModel(
          id: 'ai-${DateTime.now().millisecondsSinceEpoch}',
          text: answer,
          isUser: false,
          timestamp: DateTime.now(),
        ),
      );
    } catch (e) {
      _messages.add(
        AIMessageModel(
          id: 'err-${DateTime.now().millisecondsSinceEpoch}',
          text: 'Maaf, terjadi kendala saat memproses jawaban: $e',
          isUser: false,
          timestamp: DateTime.now(),
          isError: true,
        ),
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearHistory() {
    _messages.clear();
    _initWelcomeMessage();
    notifyListeners();
  }
}
