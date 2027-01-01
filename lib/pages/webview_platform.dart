// WebView 跨平台封装 —— 条件 import 选实现
// IO 平台用 webview_flutter，Web 用 HtmlElementView + dart:js
import 'package:flutter/widgets.dart';

import 'webview_platform_io.dart'
    if (dart.library.html) 'webview_platform_web.dart';

// 两个文件都导出同名 WebViewPlatform，条件 import 自动选对的那个
export 'webview_platform_io.dart'
    if (dart.library.html) 'webview_platform_web.dart';
