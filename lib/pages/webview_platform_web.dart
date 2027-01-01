// Web 平台实现 —— HtmlElementView iframe + dart:js_interop
import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

class WebViewPlatform {
  late final web.HTMLIFrameElement _iframe;
  final Future<void> Function()? _onLoaded;
  String? _viewType;
  static int _nextId = 0;

  bool _ready = false;
  final List<String> _pending = [];

  WebViewPlatform({Future<void> Function()? onLoaded})
      : _onLoaded = onLoaded;

  void init(String assetPath) {
    _viewType = 'wy_wv_${_nextId++}_${assetPath.hashCode}';
    _iframe = web.HTMLIFrameElement()
      ..id = _viewType!
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.border = 'none'
      ..style.overflow = 'hidden';

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType!,
      (int viewId) => _iframe,
    );

    // 先挂监听再设 src，避免加载过快漏掉 onLoad
    _iframe.onLoad.listen((_) {
      _ready = true;
      // 把加载完成前积压的脚本补执行
      final queued = List<String>.from(_pending);
      _pending.clear();
      for (final code in queued) {
        _eval(code);
      }
      _onLoaded?.call();
    });
    _iframe.src = _assetUrl(assetPath);
  }

  /// Flutter 把 pubspec 声明的 assets/web/ 发布到 assets/assets/web/
  String _assetUrl(String assetPath) {
    final path = assetPath.startsWith('assets/') ? assetPath : 'assets/$assetPath';
    return Uri.base.resolve('assets/$path').toString();
  }

  Widget buildWebView() {
    if (_viewType == null) return const SizedBox.shrink();
    return HtmlElementView(viewType: _viewType!);
  }

  Future<void> runJavaScript(String code) async {
    if (!_ready) {
      _pending.add(code);
      return;
    }
    _eval(code);
  }

  Future<String?> runJavaScriptReturningResult(String code) async {
    // 如果 iframe 还没 ready，等它加载完
    if (!_ready) {
      for (var i = 0; i < 100; i++) {
        if (_ready) break;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      if (!_ready) return null; // 等了 5 秒还没好，放弃
    }
    // iframe 刚 ready 时 contentWindow 可能还拿不到，短暂重试
    for (var i = 0; i < 20; i++) {
      final result = _eval(code);
      if (result != null) return result.toString();
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    return null;
  }

  JSAny? _eval(String code) {
    final win = _iframe.contentWindow;
    if (win == null) return null;
    try {
      return (win as JSObject).callMethod('eval'.toJS, code.toJS);
    } catch (_) {
      return null;
    }
  }

  Future<void> loadRequest(Uri uri) async {
    _iframe.src = uri.toString();
  }
}
