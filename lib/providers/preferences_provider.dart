import 'package:flutter/foundation.dart';

import '../db/repositories/preferences_repository.dart';
import '../models/preferences.dart';

/// 全局偏好 Provider
class PreferencesProvider with ChangeNotifier {
  Preferences? _prefs;
  bool _loading = true;

  Preferences? get prefs => _prefs;
  bool get loading => _loading;

  Future<void> load() async {
    try {
      _prefs = await PreferencesRepository.instance.get();
    } catch (e) {
      // 读不到就退回默认值，否则启动页会一直卡在 loading
      debugPrint('读取偏好失败，使用默认值: $e');
      _prefs = Preferences();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> reload() async {
    _loading = true;
    notifyListeners();
    await load();
  }

  Future<void> updatePrefs(Preferences Function(Preferences p) updater) async {
    if (_prefs == null) await load();
    _prefs = updater(_prefs!);
    try {
      await PreferencesRepository.instance.save(_prefs!);
    } catch (e) {
      // 写盘失败不影响界面状态，至少让本次操作在内存里生效
      debugPrint('保存偏好失败: $e');
    }
    notifyListeners();
  }

  // ===== 便捷访问 =====
  bool get autoIndent => _prefs?.autoIndent ?? true;
  bool get pageTurnAnimation => _prefs?.pageTurnAnimation ?? true;
  bool get hidePageTurnButton => _prefs?.hidePageTurnButton ?? false;
  String get homeEntry => _prefs?.homeEntry ?? 'drafts';
  String get wordCountRule => _prefs?.wordCountRule ?? 'withFullWidthSpace';
  String get themeMode => _prefs?.themeMode ?? 'warmBrown';
  bool get onboardingDone => _prefs?.onboardingDone ?? false;
  String get languageCode => _prefs?.languageCode ?? 'zh';
  bool get languageChosen => _prefs?.languageChosen ?? false;
}
