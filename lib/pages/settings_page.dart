import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../routes.dart';
import '../state/source_provider.dart';
import '../state/theme_provider.dart';

/// 我的页：按“外观 / 书源 / 应用”分组，各项收进分组卡片里。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final sourceProvider = context.watch<SourceProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionTitle('外观'),
          Card(
            child: RadioGroup<ThemeMode>(
              groupValue: themeProvider.mode,
              onChanged: (m) {
                if (m != null) themeProvider.setMode(m);
              },
              child: const Column(
                children: [
                  RadioListTile<ThemeMode>(
                    title: Text('跟随系统'),
                    value: ThemeMode.system,
                  ),
                  RadioListTile<ThemeMode>(
                    title: Text('浅色'),
                    value: ThemeMode.light,
                  ),
                  RadioListTile<ThemeMode>(
                    title: Text('深色'),
                    value: ThemeMode.dark,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const _SectionTitle('书源'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.public),
              title: const Text('书源管理'),
              subtitle: Text(
                '已启用 ${sourceProvider.enabledCount} 个 / '
                '共 ${sourceProvider.totalCount} 个书源',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  Navigator.pushNamed(context, AppRoutes.sourceManage),
            ),
          ),
          const SizedBox(height: 16),
          const _SectionTitle('应用'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('关于寻书'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pushNamed(context, AppRoutes.about),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.code),
                  title: Text('版本'),
                  subtitle: Text('1.0.0'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 分组标题。
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
