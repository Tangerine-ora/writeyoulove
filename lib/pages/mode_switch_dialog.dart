import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../models/document.dart';
import '../models/doc_mode.dart';

enum ModeSwitchResult { cancel, loadOld, regenerate }

/// 普通写作 → 排版模式：已有旧排版版本时
Future<ModeSwitchResult?> showModeVersionConflictDialog(BuildContext context) {
  return showDialog<ModeSwitchResult>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(ctx.l10n.legacyLayoutTitle),
      content: Text(ctx.l10n.legacyLayoutBody),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, ModeSwitchResult.cancel), child: Text(ctx.l10n.cancel)),
        OutlinedButton(onPressed: () => Navigator.pop(ctx, ModeSwitchResult.loadOld), child: Text(ctx.l10n.loadOldLayout)),
        ElevatedButton(onPressed: () => Navigator.pop(ctx, ModeSwitchResult.regenerate), child: Text(ctx.l10n.regenerateFromText)),
      ],
    ),
  );
}

/// 排版模式 → 普通写作：分页、背景、交互组件失效提示
Future<bool> showLayoutToNormalSwitchDialog(BuildContext context) async {
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(ctx.l10n.switchToNormalTitle),
          content: Text(ctx.l10n.layoutToNormalBody),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.l10n.cancel)),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.l10n.confirmSwitch)),
          ],
        ),
      ) ??
      false;
}
