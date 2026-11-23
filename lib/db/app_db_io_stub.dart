// 占位 stub —— 仅用于让 analyzer 能正常解析
// 构建时会被 dart.library.io / dart.library.js_interop 条件替换成真正实现

class AppDbPlatform extends AppDbPlatformBase {
  AppDbPlatform._();
  static final AppDbPlatform instance = AppDbPlatform._();

  @override
  Future<String?> readValue(String key) async => null;

  @override
  Future<void> writeValue(String key, String content) async {}
}
