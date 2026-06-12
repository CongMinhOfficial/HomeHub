import 'package:flutter/material.dart';
import '../constants/color.dart';
import '../services/sensor_service.dart';
import '../models/sensor_data.dart';
import 'dart:async';
import '../constants/app_text.dart';
import '../services/ai_service.dart';
import '../services/tts_service.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../services/mqtt_service.dart';
import 'package:mqtt_client/mqtt_browser_client.dart';

class DashboardTab extends StatefulWidget {
  final bool isDarkMode;
  const DashboardTab({super.key, required this.isDarkMode});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab>
    with SingleTickerProviderStateMixin {
  // Gọi thực thể duy nhất từ Singleton MQTT
  final MQTTService mqttService = MQTTService();

  SensorData? sensorData;
  final String esp32CamStreamUrl = "http://192.168.1.50:81/stream";
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _isAIProcessing = false;
  Timer? _silenceTimer;
  final TextEditingController _tempTextController = TextEditingController();

  // --- GETTER TRUY XUẤT DỮ LIỆU ---
  bool get _isOwnerDetected => sensorData?.isOwnerDetected ?? false;
  String get _recognizedName => sensorData?.recognizedName ?? "KHÔNG XÁC ĐỊNH";
  double get _movingDistance => sensorData?.radarDistance ?? 0.0;
  double get _stationaryDistance => sensorData?.stationaryDistance ?? 0.0;
  int get _targetEnergy => sensorData?.targetEnergy ?? 0;

  bool _isCamActive = true;
  late AnimationController _radarScanController;

  @override
  void initState() {
    super.initState();

    _radarScanController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    // 🛠️ ĐĂNG KÝ CÁC EVENT CALLBACK MQTT
    mqttService.onDataReceived = (data) {
      if (!mounted) return;

      final env = data["environment"] ?? {};
      final radar = data["radar"] ?? {};

      final double xPosMet = (radar["x_position"] ?? 0).toDouble() / 1000.0;
      final double yPosMet = (radar["y_position"] ?? 0).toDouble() / 1000.0;
      final int rawSpeed = radar["speed"] ?? 0;

      setState(() {
        sensorData = SensorData(
          temperature: (env["temperature"] ?? 0).toDouble(),
          humidity: (env["humidity"] ?? 0).toDouble(),
          co2: env["eco2"] ?? 0,
          tvoc: env["tvoc"] ?? 0,

          radarDetected: radar["is_detected"] ?? false,
          radarDistance: yPosMet,
          stationaryDistance: double.parse(xPosMet.toStringAsFixed(2)),
          targetEnergy: rawSpeed.abs(),

          wifiSignal: -55,
          battery: 100,
          isOwnerDetected: false,
          recognizedName: "Unknown",
        );
      });
    };

    mqttService.onConnectionError = (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("MQTT Error: $error"),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    };

    mqttService.onConnected = () {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Kết nối Node-RED thành công!"),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 1),
        ),
      );
    };

    // Thực hiện lệnh kết nối TCP
    mqttService.connect();
  }

  // --- 🛠️ FIX HOÀN CHỈNH ĐẨY LỆNH XUỐNG MẠCH QUA NODE-RED ---
  void _sendCommand(String topic, String payload) {
    if (mqttService.isConnected) {
      mqttService.publish("robot/bd1/control/$topic", payload);
    } else {
      debugPrint("⚠️ Lỗi: Không có kết nối tới MQTT Broker.");
    }
  }

  void _triggerReset() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Xác nhận Hệ thống"),
        content: const Text(
          "Bạn có chắc chắn muốn khởi động lại mạch điều khiển phần cứng?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Hủy"),
          ),
          TextButton(
            onPressed: () {
              _sendCommand(
                "hardware",
                "RESET",
              ); // Bắn chuỗi thô "RESET" tới topic control/hardware
              Navigator.pop(context);
            },
            child: const Text(
              "Reset ngay",
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendVoiceToAI(String command) async {
    if (_isAIProcessing) return;

    setState(() {
      _isAIProcessing = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text("Đang xử lý: $command")),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    await AIService().sendMessage(command);

    if (mounted) {
      setState(() {
        _isAIProcessing = false;
        _tempTextController.clear();
      });
    }
  }

  Future<void> _handleMicPress() async {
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
        if (status == 'done') {
          setState(() => _isListening = false);
        }
      },
      onError: (errorNotification) => debugPrint('Lỗi Mic: $errorNotification'),
    );

    if (available) {
      setState(() => _isListening = true);
      _speech.listen(
        onResult: (result) {
          final recognizedText = result.recognizedWords.trim();
          if (recognizedText.isEmpty) return;

          setState(() {
            _tempTextController.text = recognizedText;
          });

          _silenceTimer?.cancel();
          _silenceTimer = Timer(const Duration(milliseconds: 1200), () {
            final currentText = _tempTextController.text.trim();
            if (currentText.isNotEmpty && mounted && !_isAIProcessing) {
              _sendVoiceToAI(currentText);
            }
          });
        },
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 3),
        localeId: "vi_VN",
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Không thể khởi tạo microphone")),
      );
    }
  }

  void _toggleCam() {
    setState(() {
      _isCamActive = !_isCamActive;
      _sendCommand(
        "camera",
        _isCamActive ? "START" : "STOP",
      ); // Bắn "START"/"STOP"
    });
  }

  @override
  void dispose() {
    // 🛠️ FIX MEMORY LEAK: Gỡ bỏ callback dứt điểm khi hủy màn hình
    mqttService.onDataReceived = null;
    mqttService.onConnectionError = null;
    mqttService.onConnected = null;

    _radarScanController.dispose();
    _silenceTimer?.cancel();
    _speech.stop();
    _tempTextController.dispose(); // Giải phóng controller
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

    double radarRadiusRatio = (_movingDistance / 6.0).clamp(0.1, 0.9);

    return LayoutBuilder(
      builder: (context, constraints) {
        bool isWideScreen = constraints.maxWidth > 850;

        if (isWideScreen) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 1,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildSectionTitle("LIVE CAMERA STREAM", currentTextMuted),
                    const SizedBox(height: 10),
                    _buildCameraView(
                      currentCardBg,
                      currentBorder,
                      dynamicAccent,
                    ),
                    const SizedBox(height: 25),
                    _buildSectionTitle("QUICK CONTROLS", currentTextMuted),
                    const SizedBox(height: 12),
                    _buildControlRow(
                      currentCardBg,
                      currentBorder,
                      currentTextMuted,
                      dynamicAccent,
                    ),
                  ],
                ),
              ),
              VerticalDivider(width: 1, color: currentBorder.withOpacity(0.5)),
              Expanded(
                flex: 1,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildSectionTitle(
                      "ENVIRONMENT TELEMETRY",
                      currentTextMuted,
                    ),
                    const SizedBox(height: 10),
                    _buildTelemetryGrid(
                      constraints,
                      currentCardBg,
                      currentBorder,
                      currentText,
                      currentTextMuted,
                    ),
                    const SizedBox(height: 25),
                    _buildSectionTitle(
                      "MMWAVE RADAR (HLK-LD2410)",
                      currentTextMuted,
                    ),
                    const SizedBox(height: 10),
                    _buildRadarView(
                      currentCardBg,
                      currentBorder,
                      dynamicAccent,
                      radarRadiusRatio,
                      currentTextMuted,
                    ),
                  ],
                ),
              ),
            ],
          );
        } else {
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              const SizedBox(height: 10),
              _buildSectionTitle("LIVE CAMERA STREAM", currentTextMuted),
              const SizedBox(height: 10),
              _buildCameraView(currentCardBg, currentBorder, dynamicAccent),
              const SizedBox(height: 20),
              _buildSectionTitle("ENVIRONMENT TELEMETRY", currentTextMuted),
              const SizedBox(height: 10),
              _buildTelemetryGrid(
                constraints,
                currentCardBg,
                currentBorder,
                currentText,
                currentTextMuted,
              ),
              const SizedBox(height: 20),
              _buildSectionTitle("MMWAVE RADAR (HLK-LD2410)", currentTextMuted),
              const SizedBox(height: 10),
              _buildRadarView(
                currentCardBg,
                currentBorder,
                dynamicAccent,
                radarRadiusRatio,
                currentTextMuted,
              ),
              const SizedBox(height: 20),
              _buildSectionTitle("QUICK CONTROLS", currentTextMuted),
              const SizedBox(height: 10),
              _buildControlRow(
                currentCardBg,
                currentBorder,
                currentTextMuted,
                dynamicAccent,
              ),
              const SizedBox(height: 24),
            ],
          );
        }
      },
    );
  }

  // ===========================================================================
  // CÁC THÀNH PHẦN GIỮ NGUYÊN THEO UI CŨ CỦA BẠN
  // ===========================================================================
  Widget _buildSectionTitle(String title, Color textColor) {
    return Text(
      title,
      style: AppTextStyles.main(
        color: textColor,
        fontSize: AppTextSize.section,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildCameraView(Color cardBg, Color border, Color accent) {
    return Container(
      height: 240,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _isOwnerDetected ? AppColors.primary : border,
          width: _isOwnerDetected ? 2 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_isCamActive)
              Image.network(
                esp32CamStreamUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) =>
                    loadingProgress == null
                    ? child
                    : Center(child: CircularProgressIndicator(color: accent)),
                errorBuilder: (context, error, stackTrace) =>
                    _buildCameraErrorWidget(),
              )
            else
              _buildCameraOffWidget(),
            if (_isOwnerDetected)
              Positioned(
                bottom: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.face, color: Colors.white, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        _recognizedName.toUpperCase(),
                        style: AppTextStyles.terminal(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTelemetryGrid(
    BoxConstraints constraints,
    Color cardBg,
    Color border,
    Color text,
    Color textMuted,
  ) {
    bool isLarge = constraints.maxWidth > 850;
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: isLarge ? 1.2 : 0.95,
      children: [
        _buildSensorCard(
          Icons.thermostat,
          "${sensorData?.temperature ?? '--'} °C",
          "TEMP",
          cardBg,
          border,
          text,
          textMuted,
        ),
        _buildSensorCard(
          Icons.water_drop_outlined,
          "${sensorData?.humidity ?? '--'} %",
          "HUM",
          cardBg,
          border,
          text,
          textMuted,
        ),
        _buildSensorCard(
          Icons.waves,
          "${sensorData?.co2 ?? '--'} ppm",
          "eCO2",
          cardBg,
          border,
          text,
          textMuted,
        ),
        _buildSensorCard(
          Icons.air,
          "${sensorData?.tvoc ?? '--'} ppb",
          "TVOC",
          cardBg,
          border,
          text,
          textMuted,
        ),
        _buildSensorCard(
          Icons.wifi,
          "${sensorData?.wifiSignal ?? '--'} dBm",
          "WIFI",
          cardBg,
          border,
          text,
          textMuted,
        ),
        _buildSensorCard(
          Icons.battery_charging_full,
          "${sensorData?.battery ?? '--'} %",
          "BATT",
          cardBg,
          border,
          text,
          textMuted,
        ),
      ],
    );
  }

  Widget _buildRadarView(
    Color cardBg,
    Color border,
    Color accent,
    double ratio,
    Color textMuted,
  ) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: border),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          RotationTransition(
            turns: _radarScanController,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  colors: [accent.withOpacity(0.15), Colors.transparent],
                  stops: const [0.2, 1.0],
                ),
              ),
            ),
          ),
          _buildRadarRing(70, "2m", border, textMuted),
          _buildRadarRing(120, "4m", border, textMuted),
          _buildRadarRing(170, "6m", border, textMuted),
          if (sensorData?.radarDetected ?? false)
            AnimatedAlign(
              duration: const Duration(milliseconds: 500),
              alignment: Alignment(0.0, -ratio),
              child: Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.error,
                      blurRadius: 8,
                      spreadRadius: 3,
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            bottom: 10,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildRadarDataText(
                  "X_POS",
                  "${_stationaryDistance}m",
                  textMuted,
                  accent,
                ),
                _buildRadarDataText(
                  "Y_POS",
                  "${_movingDistance}m",
                  textMuted,
                  accent,
                ),
                _buildRadarDataText(
                  "SPEED",
                  "${_targetEnergy}cm/s",
                  textMuted,
                  accent,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlRow(
    Color cardBg,
    Color border,
    Color textMuted,
    Color accent,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildControlButton(
          Icons.power_settings_new,
          "RST",
          false,
          cardBg,
          border,
          textMuted,
          AppColors.error,
          _triggerReset,
        ),
        _buildControlButton(
          _isListening ? Icons.mic : Icons.mic_none,
          "MIC",
          _isListening,
          cardBg,
          border,
          textMuted,
          accent,
          _handleMicPress,
        ),
        _buildControlButton(
          _isCamActive ? Icons.videocam : Icons.videocam_off,
          "CAM",
          _isCamActive,
          cardBg,
          border,
          textMuted,
          accent,
          _toggleCam,
        ),
      ],
    );
  }

  Widget _buildCameraErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.videocam_off, color: AppColors.error, size: 36),
          const SizedBox(height: 8),
          Text(
            "LỖI KẾT NỐI ESP32-CAM",
            style: AppTextStyles.main(
              color: AppColors.error,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraOffWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.disabled_by_default_rounded,
            color: Colors.grey,
            size: 36,
          ),
          const SizedBox(height: 8),
          Text(
            "CAMERA ĐANG TẮT",
            style: AppTextStyles.main(
              color: Colors.grey,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadarRing(
    double size,
    String label,
    Color border,
    Color textMuted,
  ) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: border.withOpacity(0.4)),
      ),
      alignment: Alignment.topCenter,
      child: Text(
        label,
        style: AppTextStyles.terminal(
          color: textMuted,
          fontSize: AppTextSize.small,
        ),
      ),
    );
  }

  Widget _buildRadarDataText(
    String label,
    String value,
    Color textMuted,
    Color accent,
  ) {
    return Row(
      children: [
        Text(
          "$label: ",
          style: AppTextStyles.main(
            color: textMuted,
            fontSize: AppTextSize.value - 5,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          value,
          style: AppTextStyles.terminal(
            color: accent,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildSensorCard(
    IconData icon,
    String value,
    String title,
    Color cardBg,
    Color border,
    Color text,
    Color textMuted,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: textMuted, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.terminal(
              color: text,
              fontSize: AppTextSize.value - 2,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: AppTextStyles.main(
              color: textMuted,
              fontSize: AppTextSize.section - 3,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton(
    IconData icon,
    String label,
    bool isActive,
    Color cardBg,
    Color border,
    Color textMuted,
    Color accent,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: isActive ? accent.withOpacity(0.1) : cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isActive ? accent : border,
                width: isActive ? 1.5 : 1,
              ),
            ),
            child: Icon(icon, color: isActive ? accent : textMuted, size: 18),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTextStyles.main(
              color: isActive ? accent : textMuted,
              fontSize: AppTextSize.small - 3,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
