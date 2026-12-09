import 'package:material_ui/material_ui.dart';

import '../widgets/empty_state.dart';

/// 书架页（占位）。
/// 本地收藏存储在第二阶段实现（shared_preferences 或本地数据库），
/// 这里先保留页面骨架与空状态。
class BookshelfPage extends StatelessWidget {
  const BookshelfPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('书架')),
      body: const EmptyState(
        icon: Icons.bookmark_border,
        title: '书架还是空的',
        subtitle: '去发现页找本喜欢的书，加入书架后会出现在这里',
      ),
    );
  }
}
