import 'dart:convert';

import 'package:dart_quill_delta/dart_quill_delta.dart';

/// Delta 工具函数 —— dart_quill_delta 10.x 没有 toPlainText，自己遍历 ops
/// 统一放这里，其他 services 通过 export 或 import 引用，避免重复定义

String deltaToPlain(Delta delta) {
  final buffer = StringBuffer();
  for (final op in delta.toJson()) {
    if (op is Map<String, dynamic>) {
      final insert = op['insert'];
      if (insert is String) buffer.write(insert);
    }
  }
  return buffer.toString();
}

Delta deltaFromJsonString(String json) {
  final ops = jsonDecode(json);
  final list = ops is List ? ops : (ops as Map<String, dynamic>)['ops'] as List<dynamic>? ?? [];
  return Delta.fromJson(list);
}
