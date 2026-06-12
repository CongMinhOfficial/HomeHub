import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // 👈 1. Thêm gói Supabase vào main
import 'screens/main_navigation.dart';

Future<void> main() async {
  // Đảm bảo các dịch vụ nền của Flutter được ràng buộc chính xác khi dùng async/await
  WidgetsFlutterBinding.ensureInitialized();

  // Nạp các biến môi trường từ file .env
  await dotenv.load(fileName: ".env");

  // 2. Khởi tạo Supabase bằng cách đọc thông tin bảo mật từ file .env của bạn
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? '',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '',
  );

  runApp(const SiriCloneApp());
}

class SiriCloneApp extends StatelessWidget {
  const SiriCloneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Octopus Hub',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF141210),
      ),
      home: const MainNavigationScreen(),
      // 3. Khai báo Route đặt tên để bổ sung tính năng chuyển trang khi nhấn ĐĂNG XUẤT
      routes: {
        '/login': (context) => const Center(
          child: Text('Màn hình Đăng nhập'),
        ), // Thay bằng trang Login thực tế của bạn
      },
    );
  }
}
