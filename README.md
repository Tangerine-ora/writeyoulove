# WriteYouLove · 妙妙小工具

> 一个把「写作」和「排版」放在同一个应用里的中文创作工具：纯文本写作、可视化排版、开发者模式三种形态随你切换。

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)
![Platform](https://img.shields.io/badge/Platform-Web%20%7C%20Android%20%7C%20iOS-8B5A2B)
![License](https://img.shields.io/badge/License-MIT-green)

## 三种写作模式

| 模式 | 用途 | 特点 |
| --- | --- | --- |
| 纯文本写作 | 写小说、散文、日常稿 | 富文本编辑、自动段首缩进、按字撤销/重做 |
| 排版可视化 | 做有设计感的页面 | 所见即所得、分页、碎裂/展开特效、页面背景 |
| 开发者模式 | 想直接改源码时 | 手写 HTML / Delta，完全可控 |

三种内容独立存储（`rawTextContent` / `layoutContent` / `devContent`），来回切换不会互相覆盖；切回纯文本时按块提取，保留段落、首行缩进与页间分隔。

## 界面语言

首次启动会先让你选界面语言，之后可在「设置 → 语言 / Bahasa」随时更换：

| 语言 | 说明 |
| --- | --- |
| 中文 | 默认 |
| Bahasa Melayu（马来语） | 覆盖首页、三个编辑器、预览/发布页、设置与导出阅读器 |

## 排版特效

- **碎裂**：点击后原文按字符碎裂飞散，新句子淡入浮现；编辑时可随时点回来改原文、效果内容、字体与颜色
- **横版展开**：标题可点，展开内容接在同一句里
- **竖版展开**：展开内容挂在段末，不会把后面的文字挤走
- **分页**：`<page-setting>` / `<page-break>` 真正切页，预览与阅读页一致
- **文字衬底 / 字体 / 颜色**：效果内容可单独设字体与颜色

## 下载

| Android | iOS |
| --- | --- |
| ![Android 下载](docs/qr-android.png) | ![iOS 下载](docs/qr-ios.png) |
| 扫码直接下载 APK（arm64，约 20MB） | 扫码前往 Releases（iOS 需自签名或 TestFlight 安装） |

Android 直链：[writeyoulove-1.0.0-arm64.apk](docs/download/writeyoulove-1.0.0-arm64.apk)（arm64 架构，覆盖绝大多数现代安卓手机；安装时需允许「安装未知来源应用」）

> iOS 二维码当前指向 [Releases](https://github.com/Tangerine-ora/writeyoulove/releases/latest)。
> 等上架 TestFlight/App Store 后，替换该链接重新生成二维码即可。

## 本地运行

```bash
flutter pub get
flutter run -d edge            # Web
flutter run -d windows         # 桌面
flutter run -d android         # 安卓
```

## 构建

```bash
flutter build web --release    # 产物在 build/web
flutter build apk --release    # 产物在 build/app/outputs/flutter-apk
flutter build ios --release    # 需要 macOS + Xcode
```

Web 版构建后建议用本地静态服务打开，直接双击 `index.html` 会因为资源路径和安全策略打不开：

```bash
cd build/web
python -m http.server 8128
```

## 预览与导出

- **预览**：只读，翻页只能用底部按钮，禁止点击/键盘翻页，也不会执行自定义脚本
- **发布**：发布后的作品出现在首页「我的发布」，打开即可阅读，同样支持导出
- **导出**：生成**单文件 HTML**，内嵌阅读器，碎裂动画、展开、翻页、页面背景都与应用内一致；Web 版点击导出直接走浏览器下载

## 目录结构

```
lib/
  db/          文档存储（Web 用 shared_preferences）
  models/      Document / Preferences / DocMode
  pages/       写作页、排版编辑页、预览页、发布阅读页
  providers/   Provider 状态管理
  services/    Delta↔HTML 转换、字数统计、导出与文件保存
assets/web/
  layout_editor.html   排版模式的内嵌编辑器（iframe）
  preview.html         只读阅读器（预览/发布/导出共用同一份）
docs/                  下载二维码
```

## 技术栈

Flutter · Provider · flutter_quill · dart_quill_delta · shared_preferences · HtmlElementView + iframe（Web 平台视图）

## 已知限制

- 纯文本模式下，连续输入英文时撤销会按「一段英文」合并，中文按字撤销
- iOS 需要自签名或 TestFlight 才能安装，仓库暂未提供商店包
- 排版编辑器的弹窗都在 iframe 内部实现：Web 平台视图会挡住叠在上面的 Flutter 控件点击
