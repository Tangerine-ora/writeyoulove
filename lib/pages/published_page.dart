import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/document.dart';
import '../providers/preferences_provider.dart';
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

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesProvider>();
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          _platform.buildWebView(),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 8,
                left: 8,
                right: 8,
                bottom: 8,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withOpacity(0.5), Colors.transparent],
                ),
              ),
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
                ],
              ),
            ),
          ),
          if (!prefs.hidePageTurnButton) _buildPageTurnBar(),
        ],
      ),
    );
  }

  Widget _buildPageTurnBar() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 20,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.92),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10)],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: _currentPage > 0 ? () => _goPage(_currentPage - 1) : null,
              ),
              Text('${_currentPage + 1} / $_totalPages'),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: _currentPage < _totalPages - 1 ? () => _goPage(_currentPage + 1) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
