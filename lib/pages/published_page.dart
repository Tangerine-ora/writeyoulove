import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/document.dart';
import '../providers/preferences_provider.dart';
import '../services/export_service.dart';
import 'webview_platform.dart';

/// 已发布作品阅读页 —— 只读预览，仅底部按钮翻页
class PublishedReaderPage extends StatefulWidget {
  final Document doc;

  const PublishedReaderPage({super.key, required this.doc});

  @override
  State<PublishedReaderPage> createState() => _PublishedReaderPageState();
}

class _PublishedReaderPageState extends State<PublishedReaderPage> {
  late final WebViewPlatform _platform;
  int _currentPage = 0;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _platform = WebViewPlatform(
      onLoaded: () async {
        await _platform.runJavaScript(
          'window.__WY_PREVIEW_LOAD__(${jsonEncode(widget.doc.layoutContent)}, true);',
        );
        final count = await _platform.runJavaScriptReturningResult(
          'window.__WY_PAGE_COUNT__ || 1',
        );
        if (!mounted) return;
        setState(() => _totalPages = int.tryParse(count?.toString() ?? '1') ?? 1);
      },
    );
    _platform.init('assets/web/preview.html');
  }

  Future<void> _goPage(int idx) async {
    if (idx < 0 || idx >= _totalPages) return;
    setState(() => _currentPage = idx);
    await _platform.runJavaScript('window.__WY_GO_PAGE__($idx);');
  }

  Future<void> _export() async {
    try {
      final saved = await ExportService.instance.saveHtmlFile(widget.doc, langCode: context.l10n.code);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(kIsWeb ? context.l10n.exportedWeb(saved) : context.l10n.exportedNative(saved))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导出失败：$e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesProvider>();
    // 顶栏 / 翻页栏都放在 iframe 外面，不能叠在 WebView 上：
    // WebView 是原生 DOM 元素，叠上去的 Flutter 按钮会点不到
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 6,
              left: 4,
              right: 4,
              bottom: 6,
            ),
            color: Colors.black,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                Expanded(
                  child: Text(
                    widget.doc.title,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.exportHtml,
                  icon: const Icon(Icons.file_download_outlined, color: Colors.white),
                  onPressed: _export,
                ),
              ],
            ),
          ),
          Expanded(child: _platform.buildWebView()),
          if (!prefs.hidePageTurnButton) _buildPageTurnBar(),
        ],
      ),
    );
  }

  Widget _buildPageTurnBar() {
    return Container(
      width: double.infinity,
      color: Colors.black,
      padding: const EdgeInsets.only(top: 8, bottom: 18),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1A17),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF3A312A)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, color: Color(0xFFEDE4D6)),
                onPressed: _currentPage > 0 ? () => _goPage(_currentPage - 1) : null,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  '${_currentPage + 1} / $_totalPages',
                  style: const TextStyle(color: Color(0xFFEDE4D6), fontSize: 13),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, color: Color(0xFFEDE4D6)),
                onPressed: _currentPage < _totalPages - 1 ? () => _goPage(_currentPage + 1) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
