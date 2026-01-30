import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:sentensense/screens/home_screen.dart';
import 'package:sentensense/screens/login_screen.dart';
import 'package:sentensense/screens/register_screen.dart';
import 'package:sentensense/screens/preferences_screen.dart';
import 'package:sentensense/screens/splash_screen.dart';
import 'package:sentensense/screens/main_screen.dart';
import 'package:sentensense/screens/indexeddb_test.dart';
import 'package:sentensense/screens/card_3d_screen.dart';
import 'package:sentensense/screens/publish_sentence_screen.dart';
import 'package:sentensense/providers/user_provider.dart';
import 'package:sentensense/providers/theme_provider.dart';
import 'package:sentensense/providers/language_provider.dart';
import 'package:sentensense/providers/quote_provider.dart';
import 'package:sentensense/providers/weather_provider.dart';
import 'package:sentensense/providers/weather_scene_provider.dart';
import 'package:sentensense/providers/ai_content_provider.dart';
import 'package:sentensense/services/quote_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    try {
      databaseFactory = databaseFactoryFfiWeb;
      print('Web database factory set successfully');
    } catch (e) {
      print('Failed to initialize FFI database: $e');
    }
  }

  final userProvider = UserProvider();
  await userProvider.initialize();

  final weatherProvider = WeatherProvider();
  await weatherProvider.initialize();

  // 预加载一言缓存
  final quoteService = QuoteService();
  await quoteService.preloadCache();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<UserProvider>.value(value: userProvider),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => QuoteProvider()),
        ChangeNotifierProvider.value(value: weatherProvider),
        ChangeNotifierProvider(create: (_) => WeatherSceneProvider()),
        ChangeNotifierProvider(create: (_) => AIContentProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return Consumer<LanguageProvider>(
          builder: (context, languageProvider, child) {
            return MaterialApp(
              title: 'SentenSense',
              debugShowCheckedModeBanner: false,
              locale: languageProvider.locale,
              supportedLocales: languageProvider.supportedLocales,
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
              ],
              themeMode: themeProvider.themeMode,
              theme: themeProvider.getThemeData(),
              darkTheme: themeProvider.getThemeData(),
              initialRoute: '/',
              routes: {
                '/': (context) => const SplashScreen(),
                '/home': (context) => const MainScreen(), // 将MainScreen设为主页
                '/login': (context) => LoginScreen(),
                '/register': (context) => RegisterScreen(),
                '/preferences': (context) => const PreferencesScreen(),
                '/simple-test': (context) => const IndexedDBTestPage(),
                '/card-3d': (context) => const Card3DScreen(),
                '/publish': (context) => const PublishSentenceScreen(),
              },
            );
          },
        );
      },
    );
  }
}
