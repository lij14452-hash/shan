import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sentensense/main.dart';
import 'package:sentensense/providers/user_provider.dart';
import 'package:sentensense/providers/theme_provider.dart';
import 'package:sentensense/providers/language_provider.dart';

void main() {
  testWidgets('SentenSense app starts correctly', (WidgetTester tester) async {
    // Create and initialize providers
    final userProvider = UserProvider();
    await userProvider.initialize();

    // Pump the app with MultiProvider setup
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<UserProvider>.value(value: userProvider),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ],
        child: const MyApp(),
      ),
    );

    expect(find.text('SentenSense'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
