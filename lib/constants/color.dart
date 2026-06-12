import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color primary = Color(
    0xFF254F22,
  ); // Xanh lục chủ đạo (Nút, Tab, Online, Radar...)
  static const Color accent = Color(
    0xFFE4D6A9,
  ); // Vàng cát/Gold điểm nhấn (Viền card, Highlight, Icon...)
  // Trạng thái hệ thống (Semantic Colors)
  static const Color success = Color(
    0xFF254F22,
  ); // Đồng bộ xanh lục cho trạng thái tốt
  static const Color warning = Color(0xFFE6B450); // Vàng cảnh báo
  static const Color error = Color(
    0xFFD95763,
  ); // Đỏ báo lỗi (Lỗi mất kết nối, System Error)

  // =========================================================
  // 🌙 CẤU HÌNH DARK MODE
  // =========================================================
  static const Color darkBackground = Color(0xFF10120F);
  static const Color darkCardBg = Color(0xFF1A1F18);
  static const Color darkText = Color(0xFFF7F4EC);
  static const Color darkTextMuted = Color(0xFF889283);
  static const Color darkBorder = Color(0xFF2C3529);

  // =========================================================
  // ☀️ CẤU HÌNH LIGHT MODE
  // =========================================================
  static const Color lightBackground = Color(0xFFF6F1E4);
  static const Color lightCardBg = Color(0xFFFFF9EC);
  static const Color lightText = Color(0xFF2A2A2A);
  static const Color lightTextMuted = Color(0xFF757065);
  static const Color lightBorder = Color(0xFFE5DEC9);
}

class AppTextStyles {
  // Font chính (Inter) cho toàn bộ UI, Dashboard, Chat, Settings
  static TextStyle main({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.normal,
    required Color color,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );
  }

  // Font máy tính (JetBrains Mono) cho Telemetry, Terminal, Radar, Log hệ thống
  static TextStyle terminal({
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.normal,
    required Color color,
    double height = 1.2,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }
}
