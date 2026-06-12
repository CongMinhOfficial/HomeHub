import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'tts_service.dart';

class AIService {
  static final AIService _instance = AIService._internal();
  factory AIService() => _instance;
  AIService._internal();

  late GenerativeModel _model;
  ChatSession? _chatSession;
  bool _isInitialized = false;

  // Callback để AIChatTab cập nhật UI
  Function(String userMsg, String aiMsg)? onChatUpdate;

  Future<void> initialize() async {
    if (_isInitialized) return;

    await dotenv.load();
    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? "";

    if (apiKey.isEmpty) {
      print("⚠️ GEMINI_API_KEY chưa được cấu hình trong .env");
      return;
    }

    _model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: apiKey,
      systemInstruction: Content.system(
        "Bạn là OCTOPUS HUB, trợ lý AI điều khiển hệ thống Smart Home IoT.\n"
        "Trả lời ngắn gọn, đúng trọng tâm. Ưu tiên tiếng Việt.\n"
        "Phong cách: Chuyên nghiệp, công nghệ, giống Jarvis.",
      ),
    );
    _chatSession = _model.startChat();
    _isInitialized = true;
    print("✅ AI Service initialized");
  }

  Future<String> sendMessage(String userText) async {
    if (!_isInitialized) await initialize();
    if (userText.isEmpty) return "";

    try {
      final response = await _chatSession!.sendMessage(Content.text(userText));
      final aiResponse = response.text ?? "Không nhận được phản hồi.";

      // Cập nhật UI cho AIChatTab (nếu đang mở)
      onChatUpdate?.call(userText, aiResponse);

      // 🎤 ĐỌC GIỌNG
      await TTSService.speak(aiResponse);

      return aiResponse;
    } catch (e) {
      final errorMsg = "Lỗi kết nối AI: $e";
      print("AI Error: $e");
      await TTSService.speak(errorMsg);
      return errorMsg;
    }
  }
}
