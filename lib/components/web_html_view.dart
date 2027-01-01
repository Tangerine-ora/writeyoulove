// Web 平台 WebView 实现 —— 用 HtmlElementView iframe + JS interop
// 绕过 webview_flutter_web 那个弃用且不完整的实现
import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

/// Web 平台的 Web 视图，直接用 iframe
class WebHtmlView extends StatefulWidget {
  final String htmlAsset; // 相对路径，如 assets/web/layout_editor.html
  final void Function(WebHtmlController controller)? onCreateController;
  final void Function()? onLoaded;

  const WebHtmlView({
    super.key,
    required this.htmlAsset,
    this.onCreateController,
    this.onLoaded,
  });

  @override
  State<WebHtmlView> createState() => _WebHtmlViewState();
}

class _WebHtmlViewState extends State<WebHtmlView> {
  late final String _viewType;
  late final web.HTMLIFrameElement _iframe;
  WebHtmlController? _controller;

  static int _nextId = 0;

  @override
  void initState() {
    super.initState();
    _viewType = 'wy_webview_${_nextId++}_${widget.htmlAsset.hashCode}';
    _iframe = web.HTMLIFrameElement()
      ..id = _viewType
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.border = 'none'
      ..style.overflow = 'hidden';

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _iframe,
    );

    // 加载资产：Web 上直接拼 asset 路径（html 文件自带相对路径引用）
    final assetUrl = 'assets/${widget.htmlAsset.replaceFirst('assets/', '')}';
    _iframe.src = assetUrl;
    _iframe.onLoad.listen((_) {
      widget.onLoaded?.call();
    });

    _controller = WebHtmlController(_iframe);
    widget.onCreateController?.call(_controller!);
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}

/// Web 平台控制器 —— 直接调 iframe.contentWindow 的 JS
class WebHtmlController {
  final web.HTMLIFrameElement _iframe;

  WebHtmlController(this._iframe);

  Future<void> runJavaScript(String code) async {
    final win = _iframe.contentWindow;
    if (win == null) return;
    try {
      win.eval(code.toJS);
    } catch (_) {}
  }

  Future<String?> runJavaScriptReturningResult(String code) async {
    final win = _iframe.contentWindow;
    if (win == null) return null;
    try {
      final result = win.eval(code.toJS);
      if (result == null) return null;
      return result.toString();
    } catch (_) {
      return null;
    }
  }

  Future<void> loadFlutterAsset(String assetKey) async {
    _iframe.src = assetKey;
  }

  Future<void> loadHtmlString(String html) async {
    final uri = Uri.dataFromString(html, mimeType: 'text/html', encoding: utf8);
    _iframe.src = uri.toString();
  }
}
