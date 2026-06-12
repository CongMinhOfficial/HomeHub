import 'package:flutter/material.dart';
import '../constants/color.dart';
// removed unused import: flutter_dotenv
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../services/tts_service.dart';
import '../services/ai_service.dart';
import '../services/mqtt_service.dart';

class AIChatTab extends StatefulWidget {
  final bool isDarkMode;
  const AIChatTab({super.key, required this.isDarkMode});

  @override
  State<AIChatTab> createState() => _AIChatTabState();
}

class _AIChatTabState extends State<AIChatTab> {
  final String _ownerName = "Nguyễn";
  final stt.SpeechToText _speech = stt.SpeechToText();

  String _botName = "OCTOPUS HUB";
  final List<Map<String, String>> _messages = [];
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isThinking = false;
  bool _isListening = false;
  bool _isSending = false;
  Timer? _silenceTimer;
  String _lastSentText = "";

  @override
  void initState() {
    super.initState();

    // Khởi tạo AI Service
    AIService().initialize();

    // Đăng ký nhận cập nhật từ AI Service
    AIService().onChatUpdate = (userMsg, aiMsg) {
      if (mounted) {
        setState(() {
          _messages.add({
            "sender": "ai",
            "text": userMsg,
            "time": DateFormat('HH:mm').format(DateTime.now()),
          });
          _isThinking = false;
        });
        _scrollToBottom();
      }
    };

    _messages.add({
      "sender": "ai",
      "text":
          "Trợ lý $_botName đã sẵn sàng. Xin chào chủ nhà $_ownerName, hôm nay tôi có thể hỗ trợ gì cho bạn?",
      "time": DateFormat('HH:mm').format(DateTime.now()),
    });
  }

  void _showChangeBotNameDialog() {
    final nameController = TextEditingController(text: _botName);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Đổi Tên Chatbot AI"),
          content: TextField(
            controller: nameController,
            decoration: const InputDecoration(
              hintText: "Nhập tên trợ lý mới...",
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.primary),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Hủy", style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () {
                if (nameController.text.trim().isNotEmpty) {
                  setState(() {
                    _botName = nameController.text.trim().toUpperCase();
                  });
                  // Cập nhật tên bot trong service (nếu cần)
                  // AIService().updateBotName(_botName);
                }
                Navigator.pop(context);
              },
              child: const Text(
                "Xác nhận",
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleMicPress() async {
    if (_isThinking) return;

    if (_isListening) {
      _silenceTimer?.cancel();
      await _speech.stop();
      if (!mounted) return;
      setState(() => _isListening = false);
      await TTSService.stop();
      return;
    }

    final bool available = await _speech.initialize(
      onStatus: (status) {
        print('Mic status: $status');
        if (status == 'done') {
          setState(() => _isListening = false);
        }
      },
      onError: (errorNotification) => print('Lỗi Mic: $errorNotification'),
    );

    if (available) {
      _lastSentText = "";
      setState(() => _isListening = true);
      _speech.listen(
        onResult: (result) {
          final recognizedText = result.recognizedWords.trim();
          if (recognizedText.isEmpty) return;

          setState(() {
            _textController.text = recognizedText;
          });

          _silenceTimer?.cancel();
          _silenceTimer = Timer(const Duration(milliseconds: 1200), () {
            final currentText = _textController.text.trim();
            if (currentText.isNotEmpty &&
                mounted &&
                !_isSending &&
                !_isThinking &&
                currentText != _lastSentText) {
              print('Silence detected, sending: "$currentText"');
              _sendMessage();
            }
          });
        },
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 3),
        localeId: "vi_VN",
      );
    } else {
      print("Thiết bị không hỗ trợ nhận diện giọng nói.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Không thể khởi tạo microphone")),
      );
    }
  }

  void _sendMessage() async {
    _silenceTimer?.cancel();

    if (_isSending || _isThinking) return;

    final userText = _textController.text.trim();
    if (userText.isEmpty) return;

    if (userText == _lastSentText) {
      print('Duplicate message ignored: "$userText"');
      return;
    }

    _isSending = true;
    _lastSentText = userText;

    final currentTimeStr = DateFormat('HH:mm').format(DateTime.now());
    _textController.clear();

    setState(() {
      _messages.add({
        "sender": "user",
        "text": userText,
        "time": currentTimeStr,
      });
      _isThinking = true;
    });
    _scrollToBottom();

    // 👉 GỌI AI SERVICE ĐỂ XỬ LÝ
    await AIService().sendMessage(userText);

    // AI Service sẽ gọi onChatUpdate để cập nhật kết quả
    _isSending = false;
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _silenceTimer?.cancel();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentCardBg = widget.isDarkMode
        ? AppColors.darkCardBg
        : AppColors.lightCardBg;
    final currentBorder = widget.isDarkMode
        ? AppColors.darkBorder
        : AppColors.lightBorder;
    final currentText = widget.isDarkMode
        ? AppColors.darkText
        : AppColors.lightText;
    final currentTextMuted = widget.isDarkMode
        ? AppColors.darkTextMuted
        : AppColors.lightTextMuted;
    final dynamicAccent = widget.isDarkMode
        ? AppColors.accent
        : AppColors.primary;

    return Column(
      children: [
        // Header Avatar + Tên Bot
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: currentBorder, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: dynamicAccent.withOpacity(0.15),
                      blurRadius: 15,
                      spreadRadius: 2,
                    ),
                  ],
                  image: const DecorationImage(
                    image: NetworkImage(
                      'https://cdn-icons-png.flaticon.com/512/4712/4712109.png',
                    ),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _showChangeBotNameDialog,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _botName,
                        style: AppTextStyles.terminal(
                          color: currentText,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.edit_note, size: 14, color: dynamicAccent),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Chat Messages
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final msg = _messages[index];
              bool isAI = msg["sender"] == "ai";

              final chatBubbleBg = isAI
                  ? currentCardBg
                  : (widget.isDarkMode
                        ? const Color(0xFF232B20)
                        : const Color(0xFFEBE4D5));

              return Align(
                alignment: isAI ? Alignment.centerLeft : Alignment.centerRight,
                child: Column(
                  crossAxisAlignment: isAI
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.end,
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 14,
                      ),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.75,
                      ),
                      decoration: BoxDecoration(
                        color: chatBubbleBg,
                        borderRadius: BorderRadius.circular(18).copyWith(
                          bottomLeft: isAI
                              ? const Radius.circular(4)
                              : const Radius.circular(18),
                          bottomRight: isAI
                              ? const Radius.circular(18)
                              : const Radius.circular(4),
                        ),
                        border: Border.all(
                          color: isAI
                              ? currentBorder
                              : dynamicAccent.withOpacity(0.4),
                        ),
                      ),
                      child: Text(
                        msg["text"]!,
                        style: AppTextStyles.main(
                          color: isAI
                              ? (widget.isDarkMode
                                    ? AppColors.accent
                                    : AppColors.lightText)
                              : currentText,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(
                        left: isAI ? 8 : 0,
                        right: isAI ? 0 : 8,
                        bottom: 6,
                        top: 2,
                      ),
                      child: Text(
                        msg["time"] ?? "",
                        style: AppTextStyles.terminal(
                          color: currentTextMuted,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),

        if (_isThinking)
          Padding(
            padding: const EdgeInsets.only(left: 20, bottom: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "$_botName đang phân tích dữ liệu...",
                style: AppTextStyles.main(
                  color: currentTextMuted,
                  fontSize: 11,
                ),
              ),
            ),
          ),

        // Input Row
        Padding(
          padding: const EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: 16,
            top: 4,
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: currentCardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: currentBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _textController,
                          style: AppTextStyles.main(
                            color: currentText,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText: _isListening
                                ? "Đang nghe..."
                                : "Nhập lệnh...",
                            hintStyle: AppTextStyles.main(
                              color: _isListening
                                  ? dynamicAccent
                                  : currentTextMuted,
                              fontSize: 13,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      GestureDetector(
                        onTap: _sendMessage,
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: dynamicAccent,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          child: const Icon(
                            Icons.send,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Nút Mic
              GestureDetector(
                onTap: _handleMicPress,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isListening ? dynamicAccent : currentCardBg,
                    border: Border.all(
                      color: _isListening ? dynamicAccent : currentBorder,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      color: _isListening ? Colors.white : dynamicAccent,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
