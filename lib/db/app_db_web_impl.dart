import 'package:shared_preferences/shared_preferences.dart';

import 'app_db.dart';

/// Web 实现 —— shared_preferences 走 IndexedDB
class AppDbPlatform extends AppDbPlatformBase {
  AppDbPlatform._();
  static final AppDbPlatform instance = AppDbPlatform._();

  SharedPreferences? _prefs;

  Future<void> _ensure() async {
    if (_prefs != null) return;
    _prefs = await SharedPreferences.getInstance();
  }

  @override
  Future<String?> readValue(String key) async {
    await _ensure();
    return _prefs!.getString(key);
  }

  @override
  Future<void> writeValue(String key, String content) async {
    await _ensure();
    await _prefs!.setString(key, content);
  }
}
