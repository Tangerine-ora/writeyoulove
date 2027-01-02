import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/document.dart';
import '../models/doc_mode.dart';
import '../db/app_db.dart';
import 'file_saver.dart';
import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'delta_utils.dart';

/// 导出服务
class ExportService {
  ExportService._();
  static final ExportService instance = ExportService._();

  Future<String> exportTxt(Document doc) async => _extractPlain(doc);
  Future<String> exportMarkdown(Document doc) async => '# ${doc.title}\n\n${_extractPlain(doc)}';

  Future<String> exportHtmlPackage(Document doc, {String langCode = 'zh'}) async {
    switch (doc.docMode) {
      case DocMode.normalWrite:
        try { return deltaToPlain(deltaFromJsonString(doc.rawTextContent)); } catch (_) { return doc.rawTextContent; }
      case DocMode.layout:
        return _buildReaderHtml(doc, langCode);
      case DocMode.developer:
        return doc.devContent;
    }
  }

  /// 导出排版文档为单文件 HTML 并保存，返回给用户看的文件名 / 路径
  Future<String> saveHtmlFile(Document doc, {String langCode = 'zh'}) async {
    final html = await exportHtmlPackage(doc, langCode: langCode);
    return saveTextFile(_safeFileName(doc.title), html);
  }

  String _safeFileName(String title) {
    final name = title.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    return '${name.isEmpty ? '未命名' : name}.html';
  }

  /// 导出单文件阅读版：直接把阅读器页面（preview.html）内嵌进来，
  /// 这样碎裂动画、展开、翻页的行为和 App 内完全一致
  Future<String> _buildReaderHtml(Document doc, String langCode) async {
    final src = await rootBundle.loadString('assets/web/preview.html');
    // 正文里若带 </script> 会提前闭合脚本，把 </ 转义掉
    final payload = jsonEncode(doc.layoutContent).replaceAll('</', r'<\/');
    final lang = jsonEncode(langCode);
    final boot = '<script>window.__WY_EXPORT_LOAD__($payload, $lang);</' + 'script>';
    return src
        .replaceFirst('<title>WY Preview</title>', '<title>${_escapeText(doc.title)}</title>')
        .replaceFirst('</body>', '$boot</body>');
  }

  String _escapeText(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');

  String _extractPlain(Document doc) {
    switch (doc.docMode) {
      case DocMode.normalWrite:
        try { return deltaToPlain(deltaFromJsonString(doc.rawTextContent)); } catch (_) { return doc.rawTextContent; }
      case DocMode.layout:
      case DocMode.developer:
        return _htmlToPlain(doc.getCurrentContent());
    }
  }

  String _htmlToPlain(String html) {
    var s = html;
    s = s.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
    s = s.replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n');
    s = s.replaceAll(RegExp(r'<[^>]+>'), '');
    s = s.replaceAll('&nbsp;', ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ');
    return s.trim();
  }
}
