// 非 Web 平台保存文件：写进应用文档目录
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 保存文本文件，返回完整路径
Future<String> saveTextFile(
  String fileName,
  String content, {
  String mimeType = 'text/html;charset=utf-8',
}) async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}${Platform.pathSeparator}$fileName');
  await file.writeAsString(content);
  return file.path;
}
