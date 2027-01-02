import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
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
      appBar: AppBar(title: Text(context.l10n.prefsTitle)),
      body: prefs.loading || p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildProfileHeader(context),
                _divider(),
                _section(context.l10n.sectionNormal),
                SwitchListTile(
                  title: Text(context.l10n.autoIndent),
                  subtitle: Text(context.l10n.autoIndentDesc),
                  value: p.autoIndent,
                  onChanged: (v) => prefs.updatePrefs((pp) => pp..autoIndent = v),
                ),
                _divider(),
                _section(context.l10n.sectionLayoutPreview),
                SwitchListTile(
                  title: Text(context.l10n.pageTurnAnimation),
                  value: p.pageTurnAnimation,
                  onChanged: (v) => prefs.updatePrefs((pp) => pp..pageTurnAnimation = v),
                ),
                SwitchListTile(
                  title: Text(context.l10n.hidePageTurnButton),
                  subtitle: Text(context.l10n.hidePageTurnButtonDesc),
                  value: p.hidePageTurnButton,
                  onChanged: (v) => prefs.updatePrefs((pp) => pp..hidePageTurnButton = v),
                ),
                _divider(),
                _section(context.l10n.sectionWordCount),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'withFullWidthSpace', label: Text(context.l10n.withFullWidthSpace)),
                    ButtonSegment(value: 'withoutSpace', label: Text(context.l10n.withoutSpace)),
                  ],
                  selected: {p.wordCountRule},
                  onSelectionChanged: (s) =>
                      prefs.updatePrefs((pp) => pp..wordCountRule = s.first),
                ),
                _divider(),
                _section(context.l10n.sectionLanguage),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'zh', label: Text(context.l10n.langZh)),
                    ButtonSegment(value: 'ms', label: Text(context.l10n.langMs)),
                  ],
                  selected: {p.languageCode},
                  onSelectionChanged: (s) =>
                      prefs.updatePrefs((pp) => pp..languageCode = s.first),
                ),
                _divider(),
                _section(context.l10n.sectionTheme),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      _themeChip('warmBrown', context.l10n.themeWarm, const Color(0xFF8B5A2B)),
                      _themeChip('dark', context.l10n.themeDark, Colors.grey),
                      _themeChip('inkBlue', context.l10n.themeInk, Colors.blueGrey),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.l10n.done),
                ),
              ],
            ),
    );
  }

  Widget _buildProfileHeader(BuildContext context) {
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
              Text(context.l10n.localCreator, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF3E2723))),
              const SizedBox(height: 2),
              Text(context.l10n.localOnly, style: TextStyle(fontSize: 12, color: const Color(0xFF795548).withOpacity(0.8))),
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
