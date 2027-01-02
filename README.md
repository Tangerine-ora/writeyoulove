# WriteYouLove · 妙妙小工具

**仓库地址：<https://github.com/Tangerine-ora/writeyoulove>**

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20Web%20%7C%20iOS-8B5A2B)
![Storage](https://img.shields.io/badge/Storage-SharedPreferences-C89B5B)
![License](https://img.shields.io/badge/License-MIT-green)

## 简介

WriteYouLove 是一个用 Flutter 写的中文创作工具，把「写作」和「排版」放进同一个应用：既可以像普通记事本那样纯文本写作，也可以把文字排成有设计感的页面，再加一点碎裂、展开之类的交互效果。三种模式共用一份文档，随时切换、互不覆盖。

- 纯文本写作：富文本编辑，回车自动段首缩进，支持按字撤销/重做
- 排版可视化：所见即所得，分页、页面背景、文字碎裂 / 横竖版展开特效
- 开发者模式：直接写 HTML / Delta，完全可控
- 排版结果可以预览、发布，也可以导出成**单文件 HTML**在任意浏览器里打开
- 界面支持中文与 Bahasa Melayu（马来语），首次启动选择，之后可在设置里更换

## 界面预览

| 首页（草稿箱） | 纯文本写作 | 排版可视化编辑 |
| --- | --- | --- |
| ![首页](docs/screens/03-home.png) | ![纯文本写作](docs/screens/04-writer.png) | ![排版编辑](docs/screens/05-layout-editor.png) |

| 预览与翻页 | 开发者模式 | 设置 |
| --- | --- | --- |
| ![预览](docs/screens/06-preview.png) | ![开发者模式](docs/screens/07-developer.png) | ![设置](docs/screens/08-settings.png) |

| 首次启动选语言 | 新手引导 |
| --- | --- |
| ![选择语言](docs/screens/01-language.png) | ![新手引导](docs/screens/02-welcome.png) |

> 以上截图为 Web 版在手机尺寸（430×932）下的运行画面；真机运行照片见期末报告，不放仓库。

## 下载安装

| Android | iOS |
| --- | --- |
| ![Android 下载二维码](docs/qr-android.png) | ![iOS 下载二维码](docs/qr-ios.png) |
| 扫码直接下载 APK（arm64，约 20 MB） | 扫码前往 Releases（iOS 需自签名或 TestFlight 安装） |

- Android 安装包（GitHub Release）：[writeyoulove-1.0.0-arm64.apk](https://github.com/Tangerine-ora/writeyoulove/releases/download/v1.0.0/writeyoulove-1.0.0-arm64.apk)
- 全部版本：[Releases](https://github.com/Tangerine-ora/writeyoulove/releases)
- 仓库内备份副本：[docs/download/writeyoulove-1.0.0-arm64.apk](docs/download/writeyoulove-1.0.0-arm64.apk)

安装步骤：

1. 用手机相机或微信扫上面的 Android 二维码；
2. 在浏览器中下载 APK；
3. 打开安装包，若提示「禁止安装未知应用」，按提示允许当前浏览器安装；
4. 安装完成后打开，首次启动会让你选择界面语言。

APK 为 arm64 架构，覆盖绝大多数现代安卓手机；系统要求 Android 7.0（API 24）及以上。

## 功能

### 三种写作模式

| 模式 | 用途 | 特点 |
| --- | --- | --- |
| 纯文本写作 | 写小说、散文、日常稿 | 富文本编辑、自动段首缩进、按字撤销/重做 |
| 排版可视化 | 做有设计感的页面 | 所见即所得、分页、碎裂/展开特效、页面背景 |
| 开发者模式 | 想直接改源码时 | 手写 HTML / Delta，完全可控 |

三种内容独立存储（`rawTextContent` / `layoutContent` / `devContent`），来回切换不会互相覆盖；切回纯文本时按块提取，保留段落、首行缩进与页间分隔。

### 排版特效

- **碎裂**：点击后原文按字符碎裂飞散，新句子淡入浮现；编辑时可随时点回来改原文、效果内容、字体与颜色
- **横版展开**：标题可点，展开内容接在同一句里
- **竖版展开**：展开内容挂在段末，不会把后面的文字挤走
- **分页**：`<page-setting>` / `<page-break>` 真正切页，预览与阅读页一致
- **文字衬底 / 字体 / 颜色**：效果内容可单独设字体与颜色

### 草稿与发布

- 首页草稿箱按模式筛选、按关键词搜索，长按进入批量删除
- 排版作品可以发布，发布后出现在首页「我的发布」，点开即读
- 预览页只读：翻页只能用底部按钮，禁止点击 / 键盘翻页，也不执行自定义脚本

### 导出

导出生成**单文件 HTML**，内嵌阅读器，碎裂动画、展开、翻页、页面背景都与应用内一致：

- Web 端点击导出直接走浏览器下载；
- Android 端生成文件后调起系统分享面板，可存到「文件」或转发到别处。

### 界面语言

| 语言 | 说明 |
| --- | --- |
| 中文 | 默认 |
| Bahasa Melayu（马来语） | 覆盖首页、三个编辑器、预览/发布页、设置与导出阅读器 |

## 开发

### 技术栈

| 分类 | 选型 |
| --- | --- |
| 框架 | Flutter 3.x（Dart 3） |
| 状态管理 | Provider |
| 本地存储 | shared_preferences（Web 走 IndexedDB，Android 走 SharedPreferences） |
| 富文本 | flutter_quill + dart_quill_delta |
| 排版编辑器 | HtmlElementView / WebView 加载 `assets/web/` 下的 HTML |
| 原生交互 | MethodChannel（Android 端文件分享） |

### 数据存储

所有数据都存在本地，用 `shared_preferences` 存 JSON 字符串，一共三个键：

| 键 | 内容 |
| --- | --- |
| `wy_documents_v1` | 文档列表（标题、模式、三种内容、发布时间） |
| `wy_preferences_v1` | 偏好设置（语言、缩进、翻页动画、字号等） |
| `wy_templates_v1` | 自定义排版组件模板 |

存储层通过条件导入按平台选择实现（`lib/db/app_db.dart`），Web 与 Android 共用同一套 `AppDb` 接口，上层业务代码不感知平台差异。

### 目录结构

```
lib/
  db/          存储抽象（app_db.dart + 各平台实现）
  models/      Document / Preferences / DocMode / PageSetting…
  pages/       草稿箱、写作页、排版编辑页、预览页、发布阅读页、设置页
  providers/   Provider 状态管理
  services/    Delta↔HTML 转换、字数统计、导出与文件保存
  l10n/        中英/马来语文案
assets/web/
  layout_editor.html   排版模式的内嵌编辑器（iframe）
  preview.html         只读阅读器（预览 / 发布 / 导出共用同一份）
docs/
  screens/     界面截图
  download/    APK 备份
  qr-*.png     下载二维码
```

### 本地运行

```bash
flutter pub get
flutter run -d edge            # Web
flutter run -d windows         # 桌面
flutter run -d android         # 安卓
```

### 构建

```bash
flutter build web --release    # 产物在 build/web
flutter build apk --release --target-platform android-arm64
flutter build ios --release    # 需要 macOS + Xcode
```

Web 版构建后要用本地静态服务打开，直接双击 `index.html` 会因为资源路径和安全策略打不开：

```bash
cd build/web
python -m http.server 8128
```

## 隐私

- 所有草稿、设置、模板只保存在设备本地（shared_preferences），不上传任何服务器；
- 应用没有网络权限，不需要登录，不收集设备信息、位置、通讯录等任何数据；
- 导出 HTML 时文件写到应用自己的缓存目录，再由系统分享面板交给用户选择去向；
- 卸载应用即删除全部本地数据，仓库代码中也不包含任何用户内容。

代码以 MIT 协议开源。

## 已知限制

- 纯文本模式下连续输入英文时撤销会按「一段英文」合并，中文按字撤销
- 排版编辑器的弹窗都在 iframe 内部实现：Web 平台视图会挡住叠在上面的 Flutter 控件点击
- iOS 需要自签名或 TestFlight 才能安装，仓库暂未提供商店包
