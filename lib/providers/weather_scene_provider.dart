import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'weather_provider.dart';

class WeatherSceneProvider extends ChangeNotifier {
  // 获取当前天气对应的主题
  ThemeData getTheme(BuildContext context) {
    final weatherProvider =
        Provider.of<WeatherProvider>(context, listen: false);

    if (weatherProvider.isRainy) {
      // 雨天主题 - 深蓝色系
      return ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF2C3E50),
        primaryColorDark: const Color(0xFF1A2632),
        primaryColorLight: const Color(0xFF34495E),
        scaffoldBackgroundColor: const Color(0xFF1A2632),
        canvasColor: const Color(0xFF2C3E50),
        cardColor: Colors.black.withOpacity(0.3),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Color(0xFFE0E0E0)),
          bodyMedium: TextStyle(color: Color(0xFFB0B0B0)),
          titleLarge: TextStyle(color: Color(0xFFFFFFFF)),
          titleMedium: TextStyle(color: Color(0xFFE0E0E0)),
        ),
        iconTheme: const IconThemeData(color: Color(0xFFE0E0E0)),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF34495E),
            foregroundColor: Colors.white,
          ),
        ),
      );
    } else {
      // 默认主题
      return ThemeData(
        brightness: Brightness.light,
        primaryColor: const Color(0xFF4A90E2),
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        canvasColor: const Color(0xFFFFFFFF),
        cardColor: const Color(0xFFFFFFFF),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Color(0xFF333333)),
          bodyMedium: TextStyle(color: Color(0xFF666666)),
          titleLarge: TextStyle(color: Color(0xFF333333)),
          titleMedium: TextStyle(color: Color(0xFF444444)),
        ),
        iconTheme: const IconThemeData(color: Color(0xFF333333)),
      );
    }
  }

  // 获取当前天气对应的背景颜色
  Color getBackgroundColor(BuildContext context) {
    final weatherProvider =
        Provider.of<WeatherProvider>(context, listen: false);

    if (weatherProvider.isRainy) {
      // 雨天也使用透明背景，让渐变背景显示
      return Colors.transparent;
    } else {
      // 晴天使用透明背景，让渐变背景显示
      return Colors.transparent;
    }
  }

  // 获取当前天气对应的卡片颜色
  Color getCardColor(BuildContext context) {
    final weatherProvider =
        Provider.of<WeatherProvider>(context, listen: false);

    if (weatherProvider.isRainy) {
      return Colors.black.withOpacity(0.3);
    } else {
      return const Color(0xFFFFFFFF);
    }
  }

  // 获取当前天气对应的文本颜色
  Color getTextColor(BuildContext context) {
    final weatherProvider =
        Provider.of<WeatherProvider>(context, listen: false);

    if (weatherProvider.isRainy) {
      return const Color(0xFFE0E0E0);
    } else {
      return const Color(0xFF333333);
    }
  }

  // 获取天气相关的问候语
  String getGreeting(BuildContext context) {
    final weatherProvider =
        Provider.of<WeatherProvider>(context, listen: false);

    if (weatherProvider.isRainy) {
      return '窗外雨声潺潺，不如来读句暖心的话吧。';
    } else {
      return '愿你的心情如天气般美好。';
    }
  }

  // 获取天气相关的推荐句子类别
  String getRecommendedCategory(BuildContext context) {
    final weatherProvider =
        Provider.of<WeatherProvider>(context, listen: false);

    if (weatherProvider.isRainy) {
      return '雨';
    } else {
      return '';
    }
  }
}
