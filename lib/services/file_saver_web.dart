// Web 端保存文件：造一个 Blob，再用隐藏的 <a download> 触发浏览器下载
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// 保存文本文件，返回给用户看的文件名
Future<String> saveTextFile(
  String fileName,
  String content, {
  String mimeType = 'text/html;charset=utf-8',
}) async {
  final parts = <JSAny>[content.toJS].toJS;
  final blob = web.Blob(parts, web.BlobPropertyBag(type: mimeType));
  final url = web.URL.createObjectURL(blob);

  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..style.display = 'none';

  web.document.body!.appendChild(anchor);
  anchor.click();
  anchor.remove();

  // 立刻 revoke 有可能打断下载，延后回收
  Future<void>.delayed(const Duration(seconds: 3), () {
    web.URL.revokeObjectURL(url);
  });

  return fileName;
}
