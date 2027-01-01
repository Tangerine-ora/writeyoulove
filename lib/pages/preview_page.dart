import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/document.dart';
import '../providers/preferences_provider.dart';
import 'webview_platform.dart';

/// 排版独立只读预览页 —— 禁止键盘和点击翻页，仅底部按钮
class PreviewPage extends StatefulWidget {
  final Document doc;
  const PreviewPage({super.key, required this.doc});

  @override
  State<PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends State<PreviewPage> {
  late final WebViewPlatform _platform;
  int _currentPage = 0;
  int _totalPages = 1;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _platform = WebViewPlatform(
      onLoaded: () async {
        await _injectContent();
        if (mounted) setState(() => _initialized = true);
      },
    );
    _platform.init('assets/web/preview.html');
  }

  Future<void> _injectContent() async {
    await _platform.runJavaScript(
      'window.__WY_PREVIEW_LOAD__(${jsonEncode(widget.doc.layoutContent)}, true);',
    );
    final count = await _platform.runJavaScriptReturningResult('window.__WY_PAGE_COUNT__ || 1');
    setState(() {
      _totalPages = int.tryParse(count?.toString() ?? '1') ?? 1;
    });
  }

  Future<void> _goPage(int idx) async {
    if (idx < 0 || idx >= _totalPages) return;
    setState(() => _currentPage = idx);
    await _platform.runJavaScript('window.__WY_GO_PAGE__($idx);');
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesProvider>();
    return Scaffold(
      appBar: AppBar(title: Text('预览 · ${widget.doc.title}')),
      // 翻页栏放在 iframe 外面（而不是叠在上面）：
      // WebView 是原生 DOM 元素，叠在上面的 Flutter 按钮容易被它挡住点不到
      body: Column(
        children: [
          Expanded(child: _platform.buildWebView()),
          if (!prefs.hidePageTurnButton) _buildPageTurnBar(),
        ],
      ),
    );
  }

  Widget _buildPageTurnBar() {
    return Container(
      width: double.infinity,
      color: const Color(0xFFFDF8F0),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 8)],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(icon: const Icon(Icons.chevron_left), onPressed: _currentPage > 0 ? () => _goPage(_currentPage - 1) : null),
              Text('${_currentPage + 1} / $_totalPages'),
              IconButton(icon: const Icon(Icons.chevron_right), onPressed: _currentPage < _totalPages - 1 ? () => _goPage(_currentPage + 1) : null),
            ],
          ),
        ),
      ),
    );
  }
}
