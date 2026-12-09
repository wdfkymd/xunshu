import 'package:material_ui/material_ui.dart';

/// 关于页：简单介绍。
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('关于寻书')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.menu_book,
                    size: 36,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('寻书', style: theme.textTheme.headlineSmall),
                    Text(
                      '1.0.0',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              '寻书是一款通用的小说阅读器。书源做成可插拔的抽象接口，'
              '可以接入不同的书籍来源；当前版本内置爱丽丝书屋书源。',
            ),
            const SizedBox(height: 16),
            const Text(
              '当前版本已接入爱丽丝书屋书源；'
              '书架存储与阅读进度保存将在后续阶段实现。',
            ),
          ],
        ),
      ),
    );
  }
}
