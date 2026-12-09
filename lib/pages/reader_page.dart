import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../routes.dart';
import '../services/book_source.dart';
import '../state/source_provider.dart';
import '../widgets/empty_state.dart';

/// 阅读器：正文阅读、可调字号、上下章切换。
/// 正文渲染与阅读进度保存放在后续阶段完善。
///
/// 章节数据按书 id 从对应书源取（爱丽丝书屋的书走规则书源）。
class ReaderPage extends StatefulWidget {
  const ReaderPage({super.key, required this.args});

  final ReaderArgs args;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late final BookSource _source;

  late int _chapterIndex;
  late Future<_ChapterData> _future;
  double _fontSize = 18;

  @override
  void initState() {
    super.initState();
    _source =
        context.read<SourceProvider>().sourceForBook(widget.args.bookId);
    _chapterIndex = widget.args.chapterIndex;
    _future = _loadChapter(_chapterIndex);
  }

  Future<_ChapterData> _loadChapter(int index) async {
    final chapters = await _source.getChapters(widget.args.bookId);
    if (index < 0 || index >= chapters.length) {
      throw Exception('章节不存在');
    }
    final chapter = chapters[index];
    final content = await _source.getChapterContent(
      widget.args.bookId,
      chapter.id,
    );
    return _ChapterData(
      chapter: chapter,
      content: content,
      hasPrev: index > 0,
      hasNext: index < chapters.length - 1,
    );
  }

  void _goTo(int index) {
    setState(() {
      _chapterIndex = index;
      _future = _loadChapter(index);
    });
  }

  void _changeFontSize(double delta) {
    setState(() {
      _fontSize = (_fontSize + delta).clamp(14, 26);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<_ChapterData>(
          future: _future,
          builder: (context, snapshot) {
            return Text(snapshot.data?.chapter.title ?? '阅读');
          },
        ),
      ),
      body: FutureBuilder<_ChapterData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return const EmptyState(
              icon: Icons.error_outline,
              title: '章节加载失败',
              subtitle: '返回重试',
            );
          }
          final data = snapshot.data!;
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    data.content,
                    style: TextStyle(
                      fontSize: _fontSize,
                      height: 1.8,
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              _buildBottomBar(data),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBottomBar(_ChapterData data) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TextButton(
              onPressed: data.hasPrev ? () => _goTo(_chapterIndex - 1) : null,
              child: const Text('上一章'),
            ),
            IconButton(
              icon: const Icon(Icons.text_decrease),
              tooltip: '减小字号',
              onPressed: () => _changeFontSize(-2),
            ),
            Text(
              '${_fontSize.toInt()}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            IconButton(
              icon: const Icon(Icons.text_increase),
              tooltip: '增大字号',
              onPressed: () => _changeFontSize(2),
            ),
            TextButton(
              onPressed: data.hasNext ? () => _goTo(_chapterIndex + 1) : null,
              child: const Text('下一章'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChapterData {
  const _ChapterData({
    required this.chapter,
    required this.content,
    required this.hasPrev,
    required this.hasNext,
  });

  final Chapter chapter;
  final String content;
  final bool hasPrev;
  final bool hasNext;
}
