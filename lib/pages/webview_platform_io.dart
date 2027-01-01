// IO 平台实现 —— Android/iOS/桌面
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
    return await _controller.runJavaScriptReturningResult(code);
  }

  Future<void> loadRequest(Uri uri) async {
    await _controller.loadRequest(uri);
  }
}
