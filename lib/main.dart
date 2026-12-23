import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/home_screen.dart';
import 'l10n/app_localizations.dart';

/// Лицензии открытого ПО (экран «Лицензии», претензия п.7): тексты лежат
/// в ассетах assets/licenses/ и регистрируются в LicenseRegistry при старте.
/// Экран открывается с главного экрана (showLicensePage).
const Map<String, String> _ossLicenseAssets = {
  'shared_preferences': 'assets/licenses/shared_preferences-LICENSE.txt',
  'shared_preferences_android':
      'assets/licenses/shared_preferences_android-LICENSE.txt',
  'in_app_purchase': 'assets/licenses/in_app_purchase-LICENSE.txt',
  'in_app_purchase_android':
      'assets/licenses/in_app_purchase_android-LICENSE.txt',
  'in_app_purchase_platform_interface':
      'assets/licenses/in_app_purchase_platform_interface-LICENSE.txt',
  'url_launcher': 'assets/licenses/url_launcher-LICENSE.txt',
  'url_launcher_android': 'assets/licenses/url_launcher_android-LICENSE.txt',
  'intl': 'assets/licenses/intl-LICENSE.txt',
};

Future<void> _registerOssLicenses() async {
  for (final entry in _ossLicenseAssets.entries) {
    try {
      final text = await rootBundle.loadString(entry.value);
      LicenseRegistry.addLicense(() => Stream.value(
          LicenseEntryWithLineBreaks(<String>[entry.key], text)));
    } catch (_) {
      // Нет файла лицензии — пропускаем, приложение не роняем.
    }
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // ignore: discarded_futures
  _registerOssLicenses();
  runApp(const RuneApp());
}

class RuneApp extends StatelessWidget {
  const RuneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Руна дня',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D0D1A),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFFD700),
          brightness: Brightness.dark,
          primary: const Color(0xFFFFD700),
          surface: const Color(0xFF1A1A2E),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0D0D1A),
          elevation: 0,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1A1A2E),
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFFD700),
            foregroundColor: const Color(0xFF0D0D1A),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D0D1A),
      ),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const HomeScreen(),
    );
  }
}
