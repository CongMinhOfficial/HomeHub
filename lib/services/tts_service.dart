import 'package:flutter_tts/flutter_tts.dart';

class TTSService {
  static final FlutterTts _flutterTts = FlutterTts();

  static Future<void> speak(String text) async {
    // Cấu hình ngôn ngữ tiếng Việt
    await _flutterTts.setLanguage("vi-VN");
    await _flutterTts.setSpeechRate(0.5); // Tốc độ nói (0.0-1.0)
    await _flutterTts.setPitch(1.0); // Cao độ giọng
    await _flutterTts.setVolume(1.0); // Âm lượng

    await _flutterTts.speak(text);
  }

  static Future<void> stop() async {
    await _flutterTts.stop();
  }
}
