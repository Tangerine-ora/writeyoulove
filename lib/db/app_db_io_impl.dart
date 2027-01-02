import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

import 'app_db.dart';

/// Desktop / Mobile 实现 —— dart:io File JSON 存储
class AppDbPlatform extends AppDbPlatformBase {
  AppDbPlatform._();
  static final AppDbPlatform instance = AppDbPlatform._();

  String? _dir;

  Future<String> get _dirPath async {
    if (_dir != null) return _dir!;
    try {
      final d = await getApplicationDocumentsDirectory();
      _dir = d.path;
    } catch (_) {
      // path_provider 不可用时退回临时目录，避免整个应用读写全废
      final fallback = Directory('${Directory.systemTemp.path}/writeyoulove');
      await fallback.create(recursive: true);
      _dir = fallback.path;
    }
    return _dir!;
  }

  @override
  Future<String?> readValue(String key) async {
    try {
      final f = File('${await _dirPath}/$key');
      if (!await f.exists()) return null;
      return await f.readAsString();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeValue(String key, String content) async {
    final path = '${await _dirPath}/$key';
    await Directory(path.substring(0, path.lastIndexOf('/'))).create(recursive: true);
    await File(path).writeAsString(content, encoding: utf8);
  }
}
