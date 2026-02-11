import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ThemeProvider extends ChangeNotifier {
  static const _storage = FlutterSecureStorage(
    webOptions: WebOptions(
      dbName: 'LCH_Storage',
      publicKey: 'LCH_Key',
    ),
  );

  ThemeMode _themeMode = ThemeMode.dark;
  bool _isInitialized = false;

  ThemeProvider() {
    _init();
  }

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get isInitialized => _isInitialized;

  Future<void> _init() async {
    try {
      final saved = await _storage.read(key: 'theme_mode');
      if (saved != null) {
        _themeMode = saved == 'light' ? ThemeMode.light : ThemeMode.dark;
      }
      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      debugPrint("[Theme] Init failed: $e");
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// Toggles the application theme between light and dark.
  /// 
  /// Optimization: notifyListeners() is called immediately without awaiting
  /// storage persistent, ensuring the UI swap is perceived as instantaneous.
  void toggleTheme(bool isDark) {
    final nextMode = isDark ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode == nextMode) return;

    _themeMode = nextMode;
    notifyListeners(); 

    // Optimized persistent: wait for UI to settle before disk I/O
    Future.delayed(const Duration(milliseconds: 500), () {
      _storage.write(key: 'theme_mode', value: isDark ? 'dark' : 'light')
          .catchError((e) => debugPrint("[Theme] Sync error: $e"));
    });
  }
}