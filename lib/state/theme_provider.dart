import 'package:material_ui/material_ui.dart';

/// 主题状态：浅色 / 深色 / 跟随系统。
/// 目前只保存在内存中；后续接持久化时在这里补 shared_preferences。
class ThemeProvider extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  bool get isDark => _mode == ThemeMode.dark;

  void setMode(ThemeMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
  }

  /// 在浅色与深色之间切换（设置页提供跟随系统选项）。
  void toggleDark() {
    setMode(_mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  }
}
