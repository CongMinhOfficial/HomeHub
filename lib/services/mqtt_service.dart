import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class MQTTService {
  MqttServerClient? client;
  bool _isConnected = false;

  // Singleton pattern bảo đảm toàn app chỉ dùng duy nhất 1 kết nối
  static final MQTTService _instance = MQTTService._internal();
  factory MQTTService() => _instance;
  MQTTService._internal();

  // Callbacks chuyển tiếp dữ liệu
  Function(Map<String, dynamic>)? onDataReceived;
  Function(String)? onConnectionError;
  Function()? onConnected;
  Function()? onDisconnected;

  Future<void> connect() async {
    if (_isConnected &&
        client?.connectionStatus?.state == MqttConnectionState.connected) {
      debugPrint('ℹ️ MQTT TCP Cục bộ đã kết nối.');
      return;
    }

    // 🛠️ 1. ĐỊA CHỈ IP BROKER CỤC BỘ (NODE-RED)
    // - Nếu chạy Android Emulator: Dùng '10.0.2.2' để trỏ về localhost của máy tính.
    // - Nếu chạy Thiết bị thật (Android/iOS): Dùng đúng IP của máy tính (ví dụ '192.168.1.50').
    // - Nếu chạy Windows/macOS Desktop app: Dùng 'localhost' hoặc '127.0.0.1'.
    const String localBrokerIp = 'localhost'; // Thay đổi nếu cần thiết

    // 🛠️ 2. CỔNG MQTT TCP THUẦN (Mặc định luôn là 1883)
    const int tcpPort = 1883;

    final String clientId =
        'bd1_flutter_tcp_${DateTime.now().millisecondsSinceEpoch}';

    // Khởi tạo client với Port 1883
    client = MqttServerClient.withPort(localBrokerIp, clientId, tcpPort);

    // 🛠️ 3. TẮT WEBSOCKET ĐỂ CHẠY TCP SOCKET THUẦN
    client!.useWebSocket = false;
    client!.secure = false;
    client!.keepAlivePeriod = 30;
    client!.logging(
      on: false,
    ); // Bật true nếu muốn xem log bắt tay chi tiết của thư viện

    // Thiết lập cấu hình tin nhắn kết nối
    final connMessage = MqttConnectMessage()
        .withClientIdentifier(clientId)
        .startClean();
    client!.connectionMessage = connMessage;

    // Cấu hình các hàm sự kiện trạng thái
    client!.onConnected = () {
      debugPrint('✅ Đã kết nối tới NODE-RED qua cổng TCP Socket 1883!');
      _isConnected = true;
      onConnected?.call();
      subscribe('robot/bd1/sensors');
    };

    client!.onDisconnected = () {
      debugPrint('⚠️ Mất kết nối MQTT TCP cục bộ!');
      _isConnected = false;
      onDisconnected?.call();

      // Tự động kết nối lại sau 5 giây nếu rớt mạng
      Future.delayed(const Duration(seconds: 5), () {
        if (!_isConnected) {
          debugPrint('🔄 Đang thử kết nối lại TCP tới Node-RED...');
          connect();
        }
      });
    };

    try {
      await client!.connect();
    } catch (e) {
      debugPrint('❌ Lỗi kết nối MQTT TCP: $e');
      onConnectionError?.call(e.toString());
      _isConnected = false;
      return;
    }

    // Lắng nghe dữ liệu nhận về từ Node-RED
    client!.updates?.listen((List<MqttReceivedMessage<MqttMessage>> events) {
      if (events.isEmpty) return;

      final recMess = events[0].payload as MqttPublishMessage;
      final payload = MqttPublishPayload.bytesToStringAsString(
        recMess.payload.message,
      );

      debugPrint('📨 Nhận từ Node-RED (TCP): $payload');

      try {
        final jsonData = jsonDecode(payload) as Map<String, dynamic>;
        onDataReceived?.call(jsonData);
      } catch (e) {
        debugPrint("❌ Lỗi cấu trúc JSON từ Node-RED: $e");
      }
    });
  }

  void subscribe(String topic) {
    if (_isConnected && client != null) {
      client!.subscribe(topic, MqttQos.atMostOnce);
      debugPrint('📡 Đã Subscribe topic: $topic');
    }
  }

  void publish(String topic, String payloadString) {
    if (!_isConnected || client == null) return;

    final builder = MqttClientPayloadBuilder();
    builder.addString(payloadString);
    client!.publishMessage(topic, MqttQos.atMostOnce, builder.payload!);
    debugPrint('📤 Đã gửi lệnh tới Node-RED [$topic]: $payloadString');
  }

  void disconnect() {
    if (_isConnected && client != null) {
      client!.disconnect();
      _isConnected = false;
    }
  }

  bool get isConnected => _isConnected;
}
