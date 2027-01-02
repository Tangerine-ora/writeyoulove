// 非 Web 平台保存文件：先落盘，再调起系统分享面板（Android），用户可直接存到「文件」或转发
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const MethodChannel _shareChannel = MethodChannel('writeyoulove/share');

/// 保存文本文件并尝试调起系统分享，返回文件路径
Future<String> saveTextFile(
  String fileName,
  String content, {
  String mimeType = 'text/html;charset=utf-8',
}) async {
  final dir = await _exportDir();
  final file = File('${dir.path}${Platform.pathSeparator}$fileName');
  await file.writeAsString(content, encoding: utf8);
  try {
    await _shareChannel.invokeMethod<bool>('shareFile', {
      'path': file.path,
      'mimeType': 'text/html',
    });
  } on MissingPluginException {
    // 桌面 / iOS 没实现这个通道，文件已生成即可
  } catch (_) {
    // 分享面板被系统拦下不影响导出本身
  }
  return file.path;
}

/// 导出目录：优先应用缓存目录，拿不到就退回系统临时目录
Future<Directory> _exportDir() async {
  try {
    return await getTemporaryDirectory();
  } catch (_) {
    final fallback = Directory('${Directory.systemTemp.path}/writeyoulove_export');
    await fallback.create(recursive: true);
    return fallback;
  }
}
