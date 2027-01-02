// IO 平台实现 —— Android/iOS/桌面
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebViewPlatform {
  late final WebViewController _controller;
  final Future<void> Function()? _onLoaded;

  WebViewPlatform({Future<void> Function()? onLoaded})
      : _onLoaded = onLoaded;

  void init(String assetPath) {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFFDF8F0))
      ..enableZoom(false)
      ..setNavigationDelegate(
        NavigationDelegate(onPageFinished: (_) async {
          await _onLoaded?.call();
        }),
      )
      ..loadFlutterAsset(assetPath);
  }

  Widget buildWebView() => WebViewWidget(controller: _controller);

  Future<void> runJavaScript(String code) async {
    await _controller.runJavaScript(code);
  }

  Future<String?> runJavaScriptReturningResult(String code) async {
    final Object result = await _controller.runJavaScriptReturningResult(code);
    var text = result.toString();
    // Android 端返回的是 JSON 编码结果：字符串会带引号和转义，这里还原
    if (text.length >= 2 && text.startsWith('"') && text.endsWith('"')) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is String) text = decoded;
      } catch (_) {
        // 不是合法 JSON 就按原样返回
      }
    }
    return text;
  }

  Future<void> loadRequest(Uri uri) async {
    await _controller.loadRequest(uri);
  }
}
