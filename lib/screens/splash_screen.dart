import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sentensense/services/database_service.dart';
import 'package:sentensense/services/migration_service.dart';
import 'package:sentensense/services/user_service.dart';
import 'package:sentensense/services/data_import_service.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../providers/user_provider.dart';
import 'login_screen.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _isInitialized = false;
  String _status = 'Initializing...';

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      setState(() => _status = 'Connecting database...');

      // ① 强制数据库初始化，确保所有表都已创建
      final dbService = DatabaseService();
      await dbService.init();
      dbService.db;

      setState(() => _status = 'Checking data...');

      MigrationService();

      // 检查是否需要导入数据
      final importService = DataImportService();
      if (await importService.needImport()) {
        setState(() => _status = 'Importing data...');
        await importService.importDataFromBackend();
      }

      setState(() => _status = 'Loading user...');

      // ② 初始化用户状态
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      await userProvider.initialize();

      setState(() => _status = 'Ready!');
      _isInitialized = true;

      await Future.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;

      // ③ 根据用户是否登录决定跳转方向
      // 未登录也可以查看内容，所以直接跳转到home屏幕
      Navigator.of(context).pushReplacementNamed('/home');
    } catch (e) {
      debugPrint('Splash初始化失败: $e');
      setState(() => _status = 'Error: $e');
      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;

      // 即使初始化失败，也要确保应用可以继续运行
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              themeProvider.getThemeData().scaffoldBackgroundColor,
              themeProvider.getThemeData().colorScheme.surface,
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 应用图标
              Icon(
                Icons.format_quote,
                size: 80,
                color: themeProvider.getThemeData().colorScheme.primary,
              ),
              const SizedBox(height: 24),

              // 应用标题
              Text(
                languageProvider.getText('app_title'),
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: themeProvider.getThemeData().colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),

              // 加载指示器
              SizedBox(
                width: 200,
                child: LinearProgressIndicator(
                  backgroundColor: themeProvider
                      .getThemeData()
                      .colorScheme
                      .surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    themeProvider.getThemeData().colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 状态文字
              Text(
                _status,
                style: TextStyle(
                  fontSize: 14,
                  color:
                      themeProvider.getThemeData().colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
