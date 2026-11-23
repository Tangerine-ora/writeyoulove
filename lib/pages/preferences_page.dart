import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/preferences.dart';
import '../providers/preferences_provider.dart';

/// 设置页 —— 个人资料 + 全局偏好
class PreferencesPage extends StatelessWidget {
  const PreferencesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesProvider>();
    final p = prefs.prefs;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: prefs.loading || p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildProfileHeader(),
                _divider(),
                _section('普通写作'),
                SwitchListTile(
                  title: const Text('自动首行缩进'),
                  subtitle: const Text('回车新建段落自动加两个全角空格；Shift+Enter 软换行不触发'),
                  value: p.autoIndent,
                  onChanged: (v) => prefs.updatePrefs((pp) => pp..autoIndent = v),
                ),
                _divider(),
                _section('排版预览'),
                SwitchListTile(
                  title: const Text('翻页动画'),
                  value: p.pageTurnAnimation,
                  onChanged: (v) => prefs.updatePrefs((pp) => pp..pageTurnAnimation = v),
                ),
                SwitchListTile(
                  title: const Text('隐藏翻页按钮'),
                  subtitle: const Text('仅支持底部翻页按钮；不支持点击翻页或键盘快捷键'),
                  value: p.hidePageTurnButton,
                  onChanged: (v) => prefs.updatePrefs((pp) => pp..hidePageTurnButton = v),
                ),
                _divider(),
                _section('字数统计规则'),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'withFullWidthSpace', label: Text('含全角空格')),
                    ButtonSegment(value: 'withoutSpace', label: Text('不含空格')),
                  ],
                  selected: {p.wordCountRule},
                  onSelectionChanged: (s) =>
                      prefs.updatePrefs((pp) => pp..wordCountRule = s.first),
                ),
                _divider(),
                _section('主题（预留）'),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      _themeChip('warmBrown', '暖棕米白', const Color(0xFF8B5A2B)),
                      _themeChip('dark', '深色（待实现）', Colors.grey),
                      _themeChip('inkBlue', '墨蓝（待实现）', Colors.blueGrey),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('完成'),
                ),
              ],
            ),
    );
  }

  Widget _buildProfileHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 26,
            backgroundColor: Color(0xFF8B5A2B),
            child: Icon(Icons.person, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('本地创作者', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF3E2723))),
              const SizedBox(height: 2),
              Text('所有内容保存在本地设备', style: TextStyle(fontSize: 12, color: const Color(0xFF795548).withOpacity(0.8))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 4),
        child: Text(title,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF8B5A2B))),
      );

  Widget _divider() => const Divider(height: 1);

  Widget _themeChip(String mode, String label, Color color) {
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
      selected: mode == 'warmBrown',
      onSelected: mode == 'warmBrown' ? (_) {} : null,
    );
  }
}
