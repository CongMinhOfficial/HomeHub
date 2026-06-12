import 'package:flutter/material.dart';
import '../constants/color.dart';
import 'dashboard_tab.dart';
import 'aichat_tab.dart';
import 'system_tab.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentTab = 0;
  bool _isDarkMode = true;

  // Số lượng cảnh báo
  int _alertCount = 0;

  void _showNotifications() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _isDarkMode
          ? AppColors.darkCardBg
          : AppColors.lightCardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Notifications",
                style: AppTextStyles.main(
                  color: _isDarkMode ? AppColors.lightText : AppColors.darkText,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              if (_alertCount == 0)
                const ListTile(
                  leading: Icon(Icons.check_circle_outline),
                  title: Text("No alerts"),
                  subtitle: Text("All devices operating normally"),
                ),

              if (_alertCount > 0) ...[
                const ListTile(
                  leading: Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.orange,
                  ),
                  title: Text("Motion detected"),
                  subtitle: Text("Living Room"),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentBg = _isDarkMode
        ? AppColors.darkBackground
        : AppColors.lightBackground;

    final currentCardBg = _isDarkMode
        ? AppColors.darkCardBg
        : AppColors.lightCardBg;

    final currentBorder = _isDarkMode
        ? AppColors.darkBorder
        : AppColors.lightBorder;

    final currentTextMuted = _isDarkMode
        ? AppColors.darkTextMuted
        : AppColors.lightTextMuted;

    final currentBottomBarBg = currentCardBg;

    return Scaffold(
      backgroundColor: currentBg,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: currentBg,
        child: Stack(
          children: [
            Positioned.fill(
              child: Column(
                children: [
                  const SizedBox(height: 52),

                  Expanded(
                    child: IndexedStack(
                      index: _currentTab,
                      children: [
                        DashboardTab(isDarkMode: _isDarkMode),
                        AIChatTab(isDarkMode: _isDarkMode),
                        SystemTab(isDarkMode: _isDarkMode),
                      ],
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: currentBottomBarBg,
                      border: Border(
                        top: BorderSide(color: currentBorder, width: 1),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildNavItem(
                          0,
                          Icons.analytics_outlined,
                          "DASHBOARD",
                          currentCardBg,
                          currentBorder,
                          currentTextMuted,
                        ),
                        _buildNavItem(
                          1,
                          Icons.chat_bubble_outline,
                          "AI CHAT",
                          currentCardBg,
                          currentBorder,
                          currentTextMuted,
                        ),
                        _buildNavItem(
                          2,
                          Icons.settings_outlined,
                          "SYSTEM",
                          currentCardBg,
                          currentBorder,
                          currentTextMuted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // HEADER
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 52,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: Icon(
                        _isDarkMode ? Icons.dark_mode : Icons.light_mode,
                        color: _isDarkMode
                            ? AppColors.accent
                            : AppColors.primary,
                        size: 20,
                      ),
                      onPressed: () {
                        setState(() {
                          _isDarkMode = !_isDarkMode;
                        });
                      },
                    ),

                    IconButton(
                      onPressed: _showNotifications,
                      icon: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            Icons.notifications_none,
                            color: _isDarkMode
                                ? AppColors.accent
                                : AppColors.primary,
                            size: 22,
                          ),

                          if (_alertCount > 0)
                            Positioned(
                              right: -2,
                              top: -2,
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    _alertCount > 9
                                        ? "9+"
                                        : _alertCount.toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 8,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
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

  Widget _buildNavItem(
    int index,
    IconData icon,
    String label,
    Color cardBg,
    Color border,
    Color textMuted,
  ) {
    bool isActive = _currentTab == index;

    final Color activeColor = _isDarkMode
        ? AppColors.accent
        : AppColors.primary;

    return GestureDetector(
      onTap: () => setState(() => _currentTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 24),
        decoration: isActive
            ? BoxDecoration(
                color: _isDarkMode
                    ? AppColors.darkBackground
                    : AppColors.lightBackground,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: activeColor.withOpacity(0.5)),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isActive ? activeColor : textMuted, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTextStyles.main(
                color: isActive ? activeColor : textMuted,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
