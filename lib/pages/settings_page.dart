import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../routes.dart';
import '../state/theme_provider.dart';

/// 我的页：主题切换 + 关于入口。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('外观'),
          ),
          RadioGroup<ThemeMode>(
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
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('关于寻书'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, AppRoutes.about),
          ),
          const ListTile(
            leading: Icon(Icons.code),
            title: Text('版本'),
            subtitle: Text('1.0.0（脚手架阶段）'),
          ),
        ],
      ),
    );
  }
}
