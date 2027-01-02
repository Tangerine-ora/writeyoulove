import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart' show FlutterQuillLocalizations;
import 'package:provider/provider.dart';

import 'providers/document_provider.dart';
import 'providers/preferences_provider.dart';
import 'providers/draft_list_provider.dart';
import 'l10n/app_l10n.dart';
import 'pages/splash_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // release 模式下 widget 出错默认只给一块灰屏，这里改成把错误文本画出来，
  // 方便在真机上直接看到原因
  ErrorWidget.builder = (details) => Directionality(
        textDirection: TextDirection.ltr,
        child: Container(
          color: const Color(0xFFFDF8F0),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Text(
              '渲染出错：${details.exceptionAsString()}',
              style: const TextStyle(color: Color(0xFFB00020), fontSize: 13),
            ),
          ),
        ),
      );
  FlutterError.onError = (details) {
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };
  runApp(const WriteYouLoveApp());
}

class WriteYouLoveApp extends StatelessWidget {
  const WriteYouLoveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PreferencesProvider()..load()),
        ChangeNotifierProvider(create: (_) => DocumentProvider()),
        ChangeNotifierProvider(create: (_) => DraftListProvider()..refresh()),
      ],
      child: Consumer<PreferencesProvider>(
        builder: (ctx, prefs, _) {
          return MaterialApp(
            title: 'WriteYouLove',
            debugShowCheckedModeBanner: false,
            locale: Locale(prefs.languageCode),
            localizationsDelegates: const [
              AppL10nDelegate(),
              FlutterQuillLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppL10n.supportedLocales,
            theme: _buildTheme(),
            home: const SplashPage(),
          );
        },
      ),
    );
  }

  ThemeData _buildTheme() {
    const warmBrown = Color(0xFF8B5A2B);
    const creamWhite = Color(0xFFFBF5EA);
    const paper = Color(0xFFFFFDF8);
    const ink = Color(0xFF3E2723);
    const inkSoft = Color(0xFF7A6553);
    const line = Color(0xFFE6D8C3);
    const serif = 'Songti SC';
    const serifFallback = ['SimSun', 'Source Han Serif SC', 'Noto Serif SC', 'serif'];

    final scheme = ColorScheme.fromSeed(
      seedColor: warmBrown,
      brightness: Brightness.light,
      surface: creamWhite,
      primary: warmBrown,
      secondary: const Color(0xFFC89B5B),
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final text = base.textTheme.copyWith(
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontFamily: serif,
          fontFamilyFallback: serifFallback,
          color: ink,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5),
      titleLarge: base.textTheme.titleLarge?.copyWith(
          fontFamily: serif,
          fontFamilyFallback: serifFallback,
          color: ink,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5),
      titleMedium: base.textTheme.titleMedium?.copyWith(color: ink, fontWeight: FontWeight.w600),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(color: ink, height: 1.6),
      bodySmall: base.textTheme.bodySmall?.copyWith(color: inkSoft),
    );

    return base.copyWith(
      scaffoldBackgroundColor: creamWhite,
      textTheme: text,
      appBarTheme: const AppBarTheme(
        backgroundColor: creamWhite,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: serif,
          fontFamilyFallback: serifFallback,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
          color: ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: paper,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: line, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        titleTextStyle: const TextStyle(
          fontFamily: serif,
          fontFamilyFallback: serifFallback,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: paper,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: const TextStyle(color: Color(0xFFA08C78)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: warmBrown, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: warmBrown,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: warmBrown,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ink,
        contentTextStyle: const TextStyle(color: Color(0xFFF5EDE2)),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: ink),
      ),
    );
  }
}
