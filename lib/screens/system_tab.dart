import 'package:flutter/material.dart';
import '../constants/color.dart';
import '../services/sensor_service.dart';
import '../models/sensor_data.dart';
import 'dart:async';
import 'package:intl/intl.dart';

class SystemTab extends StatefulWidget {
  final bool isDarkMode;

  const SystemTab({super.key, required this.isDarkMode});

  @override
  State<SystemTab> createState() => _SystemTabState();
}

class _SystemTabState extends State<SystemTab> {
  StreamSubscription<SensorData?>? _sensorSubscription;
  SensorData? sensorData;
  final List<Map<String, String>> _liveLogs = [];

  // Trạng thái xử lý nội bộ để hiển thị hiệu ứng Loading khi đang quét/đăng ký
  bool _isRegisteringVoice = false;
  bool _isRegisteringFace = false;

  @override
  void initState() {
    super.initState();
    _listenToSystemData();
  }

  void _listenToSystemData() {
    _sensorSubscription = SensorService.getSensorStream().listen(
      (data) {
        if (!mounted) return;
        if (data != null) {
          setState(() {
            sensorData = data;
            _generateLiveLog(data);
          });
        }
      },
      onError: (error) {
        _addSystemLog("[ERROR] Pipeline connection broken: $error");
      },
    );
  }

  void _generateLiveLog(SensorData data) {
    String logMessage = "";
    if (data.radarDetected) {
      logMessage =
          "[RADAR] Target detected at ${data.radarDistance.toStringAsFixed(2)}m (Energy: ${data.targetEnergy}%)";
    } else if (data.isOwnerDetected) {
      logMessage =
          "[AI_VISION] Owner registered: ${data.recognizedName} in frame";
    } else {
      logMessage =
          "[SYS] Environmental telemetry nominal. Temp: ${data.temperature}°C, CO2: ${data.co2}ppm";
    }
    _addSystemLog(logMessage);
  }

  void _addSystemLog(String message) {
    final String currentTime = DateFormat('HH:mm:ss').format(DateTime.now());
    if (_liveLogs.isEmpty || _liveLogs.last['message'] != message) {
      setState(() {
        _liveLogs.add({'time': currentTime, 'message': message});
        if (_liveLogs.length > 50) _liveLogs.removeAt(0);
      });
    }
  }

  // =========================================================
  // 🎙️ LOGIC ĐĂNG KÝ GIỌNG NÓI THỰC TẾ
  // =========================================================
  Future<void> _registerVoice() async {
    if (_isRegisteringVoice) return; // Chặn bấm liên tục khi đang xử lý

    setState(() {
      _isRegisteringVoice = true;
    });
    _addSystemLog("[AUTH_REQ] Initializing Voice Biometric Pipeline...");

    try {
      // 1. Thực hiện ghi âm từ Microphone (Dùng package record hoặc flutter_sound)
      // 2. Gửi file Audio trích xuất đặc trưng sang Service xử lý giọng nói
      // await AuthService.registerVoiceProfile(); // Thay thế bằng hàm API của bạn

      // Giả lập độ trễ phần cứng phản hồi thực tế (ví dụ: bắt người dùng nói 3 giây)
      await Future.delayed(const Duration(seconds: 3));

      _addSystemLog("[SUCCESS] Voiceprint successfully enrolled into DB.");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Đăng ký sinh trắc học giọng nói thành công!"),
          ),
        );
      }
    } catch (e) {
      _addSystemLog("[ERROR] Voice registration failed: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isRegisteringVoice = false;
        });
      }
    }
  }

  // =========================================================
  // 📷 LOGIC ĐĂNG KÝ GƯƠNG MẶT THỰC TẾ
  // =========================================================
  Future<void> _registerFace() async {
    if (_isRegisteringFace) return;

    setState(() {
      _isRegisteringFace = true;
    });
    _addSystemLog(
      "[AUTH_REQ] Launching AI Face Detection and Mesh Calibration...",
    );

    try {
      // 1. Bật luồng Camera (Sử dụng camera package hoặc gọi lệnh chụp luồng từ ESP32-CAM)
      // 2. Chụp khung hình, chạy qua model trích xuất vector khuôn mặt (MediaPipe / FaceNet)
      // 3. Đẩy dữ liệu vector khuôn mặt lên database để lưu thông tin chủ nhà
      // await CameraService.captureAndEnrollFace(); // Thay thế bằng hàm xử lý hình ảnh của bạn

      // Giả lập thời gian máy ảnh lấy nét và trích xuất đặc trưng hình ảnh
      await Future.delayed(const Duration(seconds: 4));

      _addSystemLog("[SUCCESS] Face Mesh matrix saved. Token owner updated.");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Đăng ký nhận diện khuôn mặt thành công!"),
          ),
        );
      }
    } catch (e) {
      _addSystemLog("[ERROR] Face Mesh enrollment failed: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isRegisteringFace = false;
        });
      }
    }
  }

  void _logout() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Xác nhận đăng xuất"),
        content: const Text(
          "Bạn có chắc chắn muốn đăng xuất khỏi hệ thống quản trị?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Hủy"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                // await AuthService.logout();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Đã đăng xuất"),
                    backgroundColor: Colors.green,
                  ),
                );
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (route) => false,
                );
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Lỗi: $e"),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            child: const Text(
              "Đăng xuất",
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _sensorSubscription?.cancel();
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

    final terminalBg = widget.isDarkMode
        ? const Color(0xFF0D0F0C)
        : const Color(0xFF333830);
    final terminalText = AppColors.accent;

    return LayoutBuilder(
      builder: (context, constraints) {
        bool isPc = constraints.maxWidth > 800;

        Widget terminalWidget = Container(
          height: isPc ? 520 : 250,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: terminalBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: currentBorder),
          ),
          child: _liveLogs.isEmpty
              ? Center(
                  child: Text(
                    "WAITING FOR PIPELINE DATA...",
                    style: AppTextStyles.terminal(
                      color: terminalText,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : ListView.builder(
                  reverse: true,
                  itemCount: _liveLogs.length,
                  itemBuilder: (context, index) {
                    final log = _liveLogs[_liveLogs.length - 1 - index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: _buildLogLine(
                        log['time']!,
                        log['message']!,
                        terminalText,
                      ),
                    );
                  },
                ),
        );

        // Danh sách thẻ Bảo mật dùng chung cho PC và Mobile
        List<Widget> securityCards = [
          _buildActionSecurityCard(
            icon: Icons.mic,
            title: "Voice Authentication",
            subtitle: "Bấm để bắt đầu thu âm mẫu giọng mới",
            isLoading: _isRegisteringVoice,
            enabled: true, // Tiện ích này mặc định hoạt động
            onTap: _registerVoice,
            bg: currentCardBg,
            border: currentBorder,
            text: currentText,
            textMuted: currentTextMuted,
          ),
          _buildActionSecurityCard(
            icon: Icons.face,
            title: "Face Recognition",
            subtitle: "Bấm để quét và trích xuất Face Mesh",
            isLoading: _isRegisteringFace,
            enabled:
                sensorData?.isOwnerDetected ??
                true, // Đổi màu ON/OFF theo phần cứng
            onTap: _registerFace,
            bg: currentCardBg,
            border: currentBorder,
            text: currentText,
            textMuted: currentTextMuted,
          ),
        ];

        if (isPc) {
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.terminal,
                            color: currentTextMuted,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "LIVE TELEMETRY LOG",
                            style: AppTextStyles.main(
                              color: currentTextMuted,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ).copyWith(letterSpacing: 1.5),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Expanded(child: terminalWidget),
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 1,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "SECURITY MANAGEMENT",
                          style: AppTextStyles.main(
                            color: currentTextMuted,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ).copyWith(letterSpacing: 1.5),
                        ),
                        const SizedBox(height: 12),
                        ...securityCards,
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _logout,
                            icon: const Icon(Icons.logout, size: 18),
                            label: const Text(
                              "ĐĂNG XUẤT",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.error,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        Center(
                          child: Text(
                            "BD-1 OS v2.4.1 (Stable)",
                            style: AppTextStyles.terminal(
                              color: currentTextMuted.withOpacity(0.6),
                              fontSize: 12,
                            ),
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

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          children: [
            Text(
              "LIVE TELEMETRY LOG",
              style: AppTextStyles.main(
                color: currentTextMuted,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            terminalWidget,
            const SizedBox(height: 20),
            Text(
              "SECURITY MANAGEMENT",
              style: AppTextStyles.main(
                color: currentTextMuted,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            ...securityCards,
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout, size: 18),
                label: const Text(
                  "ĐĂNG XUẤT",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLogLine(String time, String logText, Color textColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$time ",
          style: AppTextStyles.terminal(
            color: const Color(0xFF8A8275),
            fontSize: 12,
          ),
        ),
        Expanded(
          child: Text(
            logText,
            style: AppTextStyles.terminal(color: textColor, fontSize: 12),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // ⚙️ WIDGET THẺ BẢO MẬT THÔNG MINH (CÓ TÍNH NĂNG BẤM)
  // =========================================================
  Widget _buildActionSecurityCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isLoading,
    required bool enabled,
    required VoidCallback onTap,
    required Color bg,
    required Color border,
    required Color text,
    required Color textMuted,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isLoading ? AppColors.accent : border,
          width: isLoading ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: isLoading
            ? null
            : onTap, // Khóa nút khi đang thực hiện tác vụ chuyên sâu
        borderRadius: BorderRadius.circular(12),
        splashColor: AppColors.accent.withOpacity(0.1),
        highlightColor: AppColors.accent.withOpacity(0.05),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Nếu đang chạy ngầm tác vụ thì hiển thị vòng xoay xử lý dữ liệu
              isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.accent,
                        ),
                      ),
                    )
                  : Icon(icon, color: AppColors.accent),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.main(
                        color: text,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isLoading ? "Processing Pipeline..." : subtitle,
                      style: AppTextStyles.main(color: textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Trạng thái phần cứng kết nối
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (enabled ? Colors.green : Colors.red).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  enabled ? "ON" : "OFF",
                  style: AppTextStyles.main(
                    color: enabled ? Colors.green : Colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
