import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../routes.dart';
import '../services/book_source.dart';
import '../state/source_provider.dart';
import '../widgets/empty_state.dart';

/// 详情页：封面、简介、章节列表。
///
/// 书属于哪个书源按书 id 判断（爱丽丝书屋的书 id 以 `alicesw:` 开头），
/// 详情数据从对应书源取，不再固定走演示书源。
class DetailPage extends StatefulWidget {
  const DetailPage({super.key, required this.bookId});

  final String bookId;

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  late final BookSource _source;
  late final Future<BookDetail> _future;

  @override
  void initState() {
    super.initState();
    _source =
        context.read<SourceProvider>().sourceForBook(widget.bookId);
    _future = _source.getDetail(widget.bookId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('书籍详情')),
      body: FutureBuilder<BookDetail>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return const EmptyState(
              icon: Icons.error_outline,
              title: '加载失败',
              subtitle: '返回重试',
            );
          }
          final detail = snapshot.data!;
          final book = detail.book;
          return _buildDetail(context, book, detail.chapters);
        },
      ),
    );
  }

  Widget _buildDetail(
    BuildContext context,
    Book book,
    List<Chapter> chapters,
  ) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCover(theme, book),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(book.title, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text('作者：${book.author}'),
                  Text('状态：${book.status}'),
                  Text('章节：${book.chapterCount}章'),
                  if (book.latestChapterTitle != null)
                    Text('最新：${book.latestChapterTitle}'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (book.tags.isNotEmpty)
          Wrap(
            spacing: 8,
            children: book.tags.map((t) => Chip(label: Text(t))).toList(),
          ),
        const SizedBox(height: 16),
        Text('简介', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(book.intro, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: chapters.isEmpty
                    ? null
                    : () => _openReader(context, book.id, 0),
                child: const Text('开始阅读'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                // 书架存储在第二阶段实现，这里先给提示。
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('加入书架功能即将上线')),
                  );
                },
                child: const Text('加入书架'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('目录（共 ${chapters.length} 章）',
            style: theme.textTheme.titleMedium),
        const Divider(),
        ...chapters.map(
          (c) => ListTile(
            title: Text(c.title),
            onTap: () => _openReader(context, book.id, c.index),
          ),
        ),
      ],
    );
  }

  /// 封面：有真实封面地址时加载网络图，失败或没有时显示占位图标。
  Widget _buildCover(ThemeData theme, Book book) {
    final coverUrl = book.coverUrl;
    return Container(
      width: 96,
      height: 132,
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: coverUrl == null
          ? Icon(
              Icons.book,
              size: 48,
              color: theme.colorScheme.onPrimaryContainer,
            )
          : Image.network(
              coverUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Icon(
                Icons.book,
                size: 48,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
    );
  }

  void _openReader(BuildContext context, String bookId, int chapterIndex) {
    Navigator.pushNamed(
      context,
      AppRoutes.reader,
      arguments: ReaderArgs(bookId: bookId, chapterIndex: chapterIndex),
    );
  }
}
