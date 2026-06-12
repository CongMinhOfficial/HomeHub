import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/sensor_data.dart'; // Đảm bảo đường dẫn này trỏ đúng về file model ở trên

class SensorService {
  static SupabaseClient get _supabase => Supabase.instance.client;
  static const String _tableName = 'sensor_logs';
  static const String esp32Ip = "http://192.168.1.50/data";

  /// =========================================================
  /// 📡 LUỒNG LẮNG NGHE DỮ LIỆU REAL-TIME (DÀNH CHO SYSTEMTAB)
  /// =========================================================
  static Stream<SensorData?> getSensorStream() {
    try {
      return _supabase
          .from(_tableName)
          .stream(primaryKey: ['id'])
          .order('created_at', ascending: false)
          .limit(1)
          .map((List<Map<String, dynamic>> snapshot) {
            if (snapshot.isEmpty) return null;
            return SensorData.fromJson(snapshot.first);
          });
    } catch (e) {
      return Stream.error("Không thể kết nối đến Realtime Pipeline: $e");
    }
  }

  /// =========================================================
  /// ☁️ LẤY DỮ LIỆU THỦ CÔNG TỪ SUPABASE
  /// =========================================================
  static Future<SensorData?> getSensorData() async {
    try {
      final response = await _supabase
          .from(_tableName)
          .select()
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response == null) return null;
      return SensorData.fromJson(response);
    } catch (e) {
      print("Lỗi khi lấy dữ liệu từ Supabase: $e");
      return null;
    }
  }

  /// =========================================================
  /// 🔌 LẤY DỮ LIỆU TRỰC TIẾP TỪ IP LAN CỦA ESP32 (DỰ PHÒNG)
  /// =========================================================
  static Future<SensorData?> getSensorDataFromLocal() async {
    try {
      final response = await http.get(Uri.parse(esp32Ip));
      if (response.statusCode == 200) {
        return SensorData.fromJson(jsonDecode(response.body));
      }
    } catch (e) {
      print("Lỗi kết nối LAN tới ESP32: $e");
    }
    return null;
  }
}