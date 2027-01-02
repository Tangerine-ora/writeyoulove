/// 三模式枚举
import '../l10n/app_l10n.dart';

enum DocMode { normalWrite, layout, developer }

extension DocModeX on DocMode {
  String get name => switch (this) {
        DocMode.normalWrite => 'normalWrite',
        DocMode.layout => 'layout',
        DocMode.developer => 'developer',
      };

  /// 模式显示名随界面语言变化
  String labelFor(AppL10n l) => switch (this) {
        DocMode.normalWrite => l.modeNormal,
        DocMode.layout => l.modeLayout,
        DocMode.developer => l.modeDev,
      };

  static DocMode fromString(String s) => switch (s) {
        'layout' => DocMode.layout,
        'developer' => DocMode.developer,
        _ => DocMode.normalWrite,
      };
}
