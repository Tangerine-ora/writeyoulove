import 'dart:convert';

import '../models/component_template.dart';
import '../models/document.dart';
import '../models/preferences.dart';

import 'app_db_io_stub.dart'
    if (dart.library.io) 'app_db_io_impl.dart'
    if (dart.library.js_interop) 'app_db_web_impl.dart';

/// 各平台实现共享的抽象基类 —— 条件 import 会自动注入真正实现
abstract class AppDbPlatformBase {
  Future<String?> readValue(String key);
  Future<void> writeValue(String key, String content);
}

/// 存储抽象层 —— 按平台选择实现
///   io          → dart:io File JSON
///   js_interop  → shared_preferences (IndexedDB)
class AppDb {
  AppDb._();
  static final AppDb instance = AppDb._();

  final AppDbPlatformBase _platform = AppDbPlatform.instance;

  String get _documentsKey => 'wy_documents_v1';
  String get _prefsKey => 'wy_preferences_v1';
  String get _templatesKey => 'wy_templates_v1';

  Future<List<Document>> loadAllDocuments() async {
    try {
      final content = await _platform.readValue(_documentsKey);
      if (content == null) return [];
      final list = jsonDecode(content) as List<dynamic>;
      return list.map((e) => Document.fromMap(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAllDocuments(List<Document> docs) async {
    final list = docs.map((d) => d.toMap()).toList();
    await _platform.writeValue(_documentsKey, jsonEncode(list));
  }

  Future<Preferences> loadPreferences() async {
    try {
      final content = await _platform.readValue(_prefsKey);
      if (content == null) return Preferences();
      return Preferences.fromMap(jsonDecode(content) as Map<String, dynamic>);
    } catch (_) {
      return Preferences();
    }
  }

  Future<void> savePreferences(Preferences p) async {
    await _platform.writeValue(_prefsKey, jsonEncode(p.toMap()));
  }

  Future<List<ComponentTemplate>> loadTemplates() async {
    try {
      final content = await _platform.readValue(_templatesKey);
      if (content == null) return [];
      final list = jsonDecode(content) as List<dynamic>;
      return list.map((e) => ComponentTemplate.fromMap(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAllTemplates(List<ComponentTemplate> ts) async {
    await _platform.writeValue(_templatesKey, jsonEncode(ts.map((t) => t.toMap()).toList()));
  }
}
