import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../routes.dart';
import '../state/source_provider.dart';
import '../widgets/book_card.dart';
import '../widgets/empty_state.dart';

/// 搜索页：按书名或作者搜索。
///
/// 只在当前已启用的书源里搜；没有启用书源时搜不到任何书。
/// 单个书源报错不拖累其他源：坏的跳过，好的照常出结果；
/// 只有全部源都失败时才显示“搜索失败”。
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();

  List<Book>? _results;
  bool _loading = false;
  String? _error;

  /// 本次搜索是否有书源报错，但仍有其他源出了结果。
  bool _partialError = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final keyword = _controller.text.trim();
    if (keyword.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
      _partialError = false;
    });
    final sources = context.read<SourceProvider>().activeSources;
    final seen = <String>{};
    final results = <Book>[];
    var anyError = false;
    for (final source in sources) {
      try {
        for (final book in await source.search(keyword)) {
          if (seen.add(book.id)) results.add(book);
        }
      } catch (_) {
        // 单个书源挂了不拖累其他源：跳过它，继续搜其余源。
        anyError = true;
      }
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (results.isNotEmpty) {
        // 有结果就展示；有源报错时顺带给个轻提示。
        _results = results;
        _partialError = anyError;
      } else if (anyError) {
        // 全部源都失败时才算搜索失败。
        _results = null;
        _error = '搜索失败，请重试';
      } else {
        _results = results;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasActiveSource =
        context.watch<SourceProvider>().activeSources.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('搜索')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: '输入书名或作者',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _controller.clear();
                    setState(() {
                      _results = null;
                      _error = null;
                      _partialError = false;
                    });
                  },
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(child: _buildBody(hasActiveSource)),
        ],
      ),
    );
  }

  Widget _buildBody(bool hasActiveSource) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return EmptyState(icon: Icons.error_outline, title: _error!);
    }
    final results = _results;
    if (results == null) {
      return EmptyState(
        icon: Icons.search,
        title: '搜一搜',
        subtitle: hasActiveSource
            ? '试试搜书名或作者名'
            : '当前没有启用的书源，去“我的 - 书源管理”里启用一个吧',
      );
    }
    if (results.isEmpty) {
      return const EmptyState(
        icon: Icons.search_off,
        title: '没有找到相关书籍',
        subtitle: '换个关键词试试',
      );
    }
    return Column(
      children: [
        if (_partialError)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Icon(Icons.warning_amber_outlined, size: 16),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '部分书源搜索失败，仅显示已搜到的结果',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: ListView.separated(
            itemCount: results.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final book = results[index];
              return BookCard(
                book: book,
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.detail,
                  arguments: book.id,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
