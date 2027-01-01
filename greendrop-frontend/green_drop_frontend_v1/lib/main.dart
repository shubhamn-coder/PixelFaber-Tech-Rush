import 'package:flutter/material.dart';
import 'screens/splash/splash_screen.dart';

void main() {
  // 1. Ensure Flutter Engine bindings are initialized before app launch
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Launch root application immediately for instant cold start
  runApp(const GreenDropApp());

  // 3. Defer non-critical SDK initializations to post-frame callback
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _initializeBackgroundServices();
  });
}

void _initializeBackgroundServices() {
  // Non-blocking background initializations (analytics, logging, caches)
  debugPrint('GreenDrop: Non-critical background services initialized post-frame.');
}

class GreenDropApp extends StatelessWidget {
  const GreenDropApp({super.key});

  // Shared design tokens — executive forest green on light, smooth bubble blue
  static const Color _bubbleBlueBg = Color(0xFFEDF7FE);
  static const Color _borderColor = Color(0xFFCFE4F3);
  static const Color _inputBorder = Color(0xFFC5DDED);
  static const Color _inkPrimary = Color(0xFF0F2530);
  static const Color _inkSecondary = Color(0xFF4A6270);
  static const Color _brandGreen = Color(0xFF1F4E3A);
  static const Color _brandGreenDeep = Color(0xFF173B2B);

  // Cached Theme Data to avoid recalculation on every build frame
  static final ThemeData _appTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _brandGreen,
      primary: _brandGreen,
      secondary: const Color(0xFF3E6B56),
      surface: Colors.white,
      onSurface: _inkPrimary,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: _bubbleBlueBg,
    canvasColor: _bubbleBlueBg,
    dividerTheme: const DividerThemeData(
      color: _borderColor,
      thickness: 1,
      space: 1,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _borderColor, width: 1),
      ),
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: _brandGreen,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 16.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.15,
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: Colors.white,
      unselectedLabelColor: Colors.white70,
      indicatorColor: Colors.white,
      indicatorSize: TabBarIndicatorSize.tab,
      labelStyle: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, letterSpacing: 0.2),
      unselectedLabelStyle: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(color: _inkPrimary, fontWeight: FontWeight.w700, letterSpacing: -0.2),
      titleLarge: TextStyle(color: _inkPrimary, fontWeight: FontWeight.w700, letterSpacing: 0.05),
      titleMedium: TextStyle(color: _inkPrimary, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(color: _inkPrimary, fontSize: 14.5, height: 1.4),
      bodyMedium: TextStyle(color: _inkPrimary, fontSize: 13.5, height: 1.4),
      bodySmall: TextStyle(color: _inkSecondary, fontSize: 12, height: 1.35),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      labelStyle: const TextStyle(color: _inkSecondary, fontSize: 13),
      hintStyle: const TextStyle(color: Color(0xFF6B818F), fontSize: 13.2),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _brandGreenDeep, width: 1.5),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: _brandGreen,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, letterSpacing: 0.1),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _brandGreen,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        side: const BorderSide(color: _brandGreen, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: _brandGreen,
      foregroundColor: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      side: const BorderSide(color: _borderColor),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: _inkPrimary),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: _borderColor),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: _brandGreen,
      titleTextStyle: TextStyle(
        color: _inkPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      subtitleTextStyle: TextStyle(
        color: _inkSecondary,
        fontSize: 12,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: const TextStyle(
        color: _inkPrimary,
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      height: 66,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Color(0xFFE1EBE2),
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5, letterSpacing: 0.1),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GreenDrop',
      debugShowCheckedModeBanner: false,
      theme: _appTheme,
      home: const SplashScreen(),
    );
  }
}
