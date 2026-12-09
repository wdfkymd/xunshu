import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'routes.dart';
import 'state/source_provider.dart';
import 'state/theme_provider.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const AppRoot());
}

/// 根组件：挂载全局状态，再挂 MaterialApp。
/// 测试直接 pump 这个组件即可覆盖完整启动链路。
class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => SourceProvider()..load()),
      ],
      child: const XunshuApp(),
    );
  }
}

/// MaterialApp 本体：从 ThemeProvider 取主题模式。
class XunshuApp extends StatelessWidget {
  const XunshuApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeProvider>().mode;
    return MaterialApp(
      title: '寻书',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      initialRoute: AppRoutes.home,
    );
  }
}
