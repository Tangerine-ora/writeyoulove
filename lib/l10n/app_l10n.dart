import 'package:flutter/material.dart';

/// 应用文案本地化 —— 中文 / 马来语（Bahasa Melayu）
///
/// 采用手写表而不是 intl 代码生成，原因：
/// 1. 只有一个额外语种，代码生成带来的构建复杂度不划算；
/// 2. 文案里带参数的地方都在方法里直接插值，读代码时能一眼看出占位符。
class AppL10n {
  final String code;

  const AppL10n(this.code);

  static const String zhCode = 'zh';
  static const String msCode = 'ms';

  static const List<Locale> supportedLocales = [
    Locale(zhCode),
    Locale(msCode),
  ];

  bool get isMalay => code == msCode;

  /// 取当前语种文案；上下文里没有本地化时退回中文
  static AppL10n of(BuildContext context) {
    return Localizations.of<AppL10n>(context, AppL10n) ?? const AppL10n(zhCode);
  }

  String _s(String zh, String ms) => isMalay ? ms : zh;

  // ===== 通用 =====
  String get appName => 'WriteYouLove';
  String get saved => _s('已保存', 'Disimpan');
  String get published => _s('已发布', 'Diterbitkan');
  String get cancel => _s('取消', 'Batal');
  String get save => _s('保存', 'Simpan');
  String get close => _s('关闭', 'Tutup');
  String get done => _s('完成', 'Selesai');
  String get create => _s('创建', 'Cipta');
  String get export => _s('导出', 'Eksport');
  String get publish => _s('发布', 'Terbitkan');
  String get settings => _s('设置', 'Tetapan');
  String get preview => _s('预览', 'Pratonton');
  String get insert => _s('插入', 'Sisip');
  String get undo => _s('撤销', 'Batal buat');
  String get redo => _s('重做', 'Buat semula');

  String selectedCount(int n) => _s('已选 $n 项', '$n dipilih');
  String wordCount(int n) => _s('字数：$n', 'Perkataan: $n');
  String charCount(int n) => _s('$n 字符', '$n aksara');
  String pageCount(int n) => _s('共 $n 页', '$n halaman');

  // ===== 三种模式 =====
  String get modeNormal => _s('普通写作', 'Penulisan biasa');
  String get modeLayout => _s('排版模式', 'Mod susun atur');
  String get modeDev => _s('开发者模式', 'Mod pembangun');
  String get modePrefix => _s('模式：', 'Mod: ');

  // ===== 首页 / 草稿列表 =====
  String get guideTitle => _s('欢迎来到 WriteYouLove', 'Selamat datang ke WriteYouLove');
  String get guideModesTitle => _s('三种模式', 'Tiga mod');
  String get guideModesDesc => _s(
        '普通写作、排版可视化、开发者模式，三套内容互不覆盖，随时切换。',
        'Penulisan biasa, susun atur visual dan mod pembangun. Ketiga-tiganya disimpan berasingan dan boleh ditukar bila-bila masa.',
      );
  String get guideEffectTitle => _s('排版效果', 'Kesan susun atur');
  String get guideEffectDesc => _s(
        '点「文字碎裂 / 展开」插入效果，之后点组件随时改内容、字体和颜色。',
        'Ketik "Pecahan teks / Kembang" untuk menyisip kesan, kemudian ketik komponen itu untuk menukar kandungan, fon dan warna.',
      );
  String get guidePublishTitle => _s('预览与发布', 'Pratonton dan terbit');
  String get guidePublishDesc => _s(
        '预览里可以翻页查看效果，满意后发布成可阅读的作品。',
        'Dalam pratonton anda boleh menukar halaman untuk melihat kesan, kemudian terbitkan sebagai karya yang boleh dibaca.',
      );
  String get guideBrowse => _s('先逛逛', 'Lihat dulu');
  String get guideOpenDemo => _s('打开示例', 'Buka contoh');

  String get batchDelete => _s('批量删除', 'Padam pilihan');
  String get help => _s('新手引导', 'Panduan');
  String get filterSearch => _s('筛选与搜索', 'Tapis dan cari');
  String get exitSelect => _s('退出选择', 'Keluar pilihan');
  String get sectionPublished => _s('我的发布', 'Terbitan saya');
  String get sectionDrafts => _s('草稿', 'Draf');
  String get noSummary => _s('暂无简介', 'Tiada ringkasan');
  String get searchHint => _s('搜索标题或正文…', 'Cari tajuk atau kandungan…');
  String get filterAll => _s('全部', 'Semua');
  String filterChip(String label) => _s('筛选：$label', 'Tapis: $label');
  String searchChip(String kw) => _s('搜索：$kw', 'Cari: $kw');

  String get modePickTitle => _s('选择创作模式', 'Pilih mod penulisan');
  String get modeNormalDesc => _s('适合写小说、散文、日常稿', 'Sesuai untuk novel, esei dan catatan harian');
  String get modeLayoutDesc => _s('WebView 所见即所得，支持分页', 'WYSIWYG dalam WebView, menyokong penomboran halaman');
  String get modeDevDesc => _s('手写原生 HTML，完全可控', 'Tulis HTML asli sendiri, kawalan penuh');

  String get enterTitle => _s('输入标题', 'Masukkan tajuk');
  String get docTitleLabel => _s('文档标题', 'Tajuk dokumen');
  String get untitled => _s('未命名文档', 'Dokumen tanpa tajuk');
  String get draftBadge => _s('草稿', 'Draf');
  String get emptyDrafts => _s('没有草稿，点右下角 + 创建新文档', 'Tiada draf. Ketik + di kanan bawah untuk dokumen baharu');
  String get emptyContent => _s('（空）', '(kosong)');
  String layoutChars(int n) => _s('排版模式 · $n 字符', 'Mod susun atur · $n aksara');
  String devChars(int n) => _s('开发者模式 · $n 字符', 'Mod pembangun · $n aksara');
  String todayAt(String time) => _s('今天 $time', 'Hari ini $time');

  // ===== 编辑器标题 / 工具条 =====
  String layoutTitle(String t) => _s('排版 · $t', 'Susun atur · $t');
  String devTitle(String t) => _s('开发者 · $t', 'Pembangun · $t');
  String previewTitle(String t) => _s('预览 · $t', 'Pratonton · $t');

  String get viewSource => _s('查看源码', 'Lihat kod');
  String get backToVisual => _s('返回可视化', 'Kembali ke visual');
  String get switchToNormal => _s('切换到普通写作', 'Tukar ke penulisan biasa');
  String get switchToLayout => _s('切换到排版模式', 'Tukar ke mod susun atur');
  String get sourceHint => _s('微调源码，新手推荐用可视化编辑器', 'Ubah kod secara halus; pemula digalakkan guna editor visual');
  String get layerTodo => _s('页面层级设置（待实现）', 'Tetapan lapisan halaman (belum tersedia)');
  String get pageTurnHint => _s('翻页动画偏好（去设置页调整）', 'Keutamaan animasi halaman (ubah di Tetapan)');
  String switchFailed(Object e) => _s('切换失败：$e', 'Gagal menukar: $e');
  String exportedWeb(String name) => _s('已导出 $name，请在浏览器下载里查看', '$name telah dieksport, semak muat turun pelayar');
  String exportedNative(String path) => _s('已生成 $path，在分享面板里保存即可', 'Fail $path dijana, simpan melalui panel kongsi');
  String get exportHtml => _s('导出 HTML', 'Eksport HTML');

  String get insertPage => _s('插入空白页', 'Sisip halaman kosong');
  String get duplicatePage => _s('复制当前页', 'Salin halaman ini');
  String get deletePage => _s('删除当前页', 'Padam halaman ini');
  String get bgSetting => _s('背景设置', 'Tetapan latar');
  String get zLayer => _s('页面层级', 'Lapisan halaman');
  String get expandHorizontal => _s('横版展开', 'Kembang melintang');
  String get expandVertical => _s('竖版展开', 'Kembang menegak');
  String get shatter => _s('文字碎裂', 'Pecahan teks');
  String get pagebreakAnchor => _s('翻页锚点', 'Penanda halaman');
  String get textBg => _s('文字衬底', 'Latar teks');
  String get fontFamilyLabel => _s('字体', 'Fon');
  String get textColor => _s('文字颜色', 'Warna teks');

  String get realtimePreview => _s('实时预览', 'Pratonton langsung');
  String get saveDraft => _s('保存草稿', 'Simpan draf');
  String get refreshPreview => _s('刷新预览', 'Muat semula pratonton');
  String get registerTemplate => _s('注册为模板', 'Daftar sebagai templat');
  String get registerTemplateTitle => _s('注册为组件模板', 'Daftar sebagai templat komponen');
  String get templateName => _s('模板名称', 'Nama templat');
  String get templateIllegal => _s('模板非法：不得包含 script / iframe', 'Templat tidak sah: tidak boleh mengandungi script / iframe');
  String get templateRegistered => _s('模板已注册', 'Templat didaftarkan');
  String get templateLib => _s('组件模板库', 'Pustaka templat komponen');
  String get devHtmlPlaceholder => _s(
        '<!doctype html>\n<html>\n  <body>\n    自由编写 HTML…\n  </body>\n</html>',
        '<!doctype html>\n<html>\n  <body>\n    Tulis HTML dengan bebas…\n  </body>\n</html>',
      );
  String get blankDoc => _s('空白', 'Kosong');

  // ===== 设置页 =====
  String get prefsTitle => _s('设置', 'Tetapan');
  String get sectionNormal => _s('普通写作', 'Penulisan biasa');
  String get autoIndent => _s('自动首行缩进', 'Inden baris pertama automatik');
  String get autoIndentDesc => _s(
        '回车新建段落自动加两个全角空格；Shift+Enter 软换行不触发',
        'Enter pada perenggan baharu menambah dua ruang penuh; Shift+Enter (baris baharu lembut) tidak mencetuskannya',
      );
  String get sectionLayoutPreview => _s('排版预览', 'Pratonton susun atur');
  String get pageTurnAnimation => _s('翻页动画', 'Animasi menukar halaman');
  String get hidePageTurnButton => _s('隐藏翻页按钮', 'Sembunyikan butang halaman');
  String get hidePageTurnButtonDesc => _s(
        '仅支持底部翻页按钮；不支持点击翻页或键盘快捷键',
        'Hanya butang halaman di bawah disokong; ketikan atau pintasan papan kekunci tidak disokong',
      );
  String get sectionWordCount => _s('字数统计规则', 'Peraturan kiraan perkataan');
  String get withFullWidthSpace => _s('含全角空格', 'Termasuk ruang penuh');
  String get withoutSpace => _s('不含空格', 'Tanpa ruang');
  String get sectionTheme => _s('主题（预留）', 'Tema (akan datang)');
  String get themeWarm => _s('暖棕米白', 'Coklat hangat & krim');
  String get themeDark => _s('深色（待实现）', 'Gelap (akan datang)');
  String get themeInk => _s('墨蓝（待实现）', 'Biru dakwat (akan datang)');
  String get localCreator => _s('本地创作者', 'Penulis tempatan');
  String get localOnly => _s('所有内容保存在本地设备', 'Semua kandungan disimpan pada peranti ini');
  String get sectionLanguage => _s('语言 / Bahasa', 'Bahasa / 语言');
  String get langZh => _s('中文', 'Cina');
  String get langMs => _s('马来语', 'Bahasa Melayu');
  String get chooseLanguageTitle => _s('选择界面语言', 'Pilih bahasa antara muka');
  String get chooseLanguageHint => _s('之后随时可以在设置里更换', 'Boleh ditukar kemudian di Tetapan');
  String get chooseLanguageZhDesc => _s('中文界面', 'Antara muka Cina');
  String get chooseLanguageMsDesc => _s('马来语界面', 'Antara muka Bahasa Melayu');

  // ===== 模式切换对话框 =====
  String get legacyLayoutTitle => _s('检测到历史排版版本', 'Versi susun atur lama dikesan');
  String get legacyLayoutBody => _s('此文档存在旧排版版本，切换前请选择：', 'Dokumen ini mempunyai versi susun atur lama. Pilih sebelum menukar:');
  String get loadOldLayout => _s('加载旧排版', 'Muat susun atur lama');
  String get regenerateFromText => _s('用当前文本重新生成', 'Hasilkan semula daripada teks semasa');
  String get switchToNormalTitle => _s('切换到普通写作模式', 'Tukar ke mod penulisan biasa');
  String get layoutToNormalBody => _s(
        '以下排版元素将失效：分页标记、单页背景、交互组件。\n\n排版数据保留在原字段不会被清空，下次切回排版仍可恢复。',
        'Elemen susun atur berikut tidak akan berkesan: penanda halaman, latar setiap halaman dan komponen interaktif.\n\nData susun atur kekal dalam medan asalnya dan akan pulih apabila anda bertukar kembali ke mod susun atur.',
      );
  String get confirmSwitch => _s('确定切换', 'Sahkan tukar');
}

/// 本地化委托 —— 注册进 MaterialApp.localizationsDelegates
class AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const AppL10nDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == AppL10n.zhCode || locale.languageCode == AppL10n.msCode;

  @override
  Future<AppL10n> load(Locale locale) async => AppL10n(locale.languageCode);

  @override
  bool shouldReload(AppL10nDelegate old) => false;
}

/// 便于在任意 widget 里写 `context.l10n.saved`
extension AppL10nContext on BuildContext {
  AppL10n get l10n => AppL10n.of(this);
}
