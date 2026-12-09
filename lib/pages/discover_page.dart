import 'package:material_ui/material_ui.dart';

import '../models/book.dart';
import '../routes.dart';
import '../services/demo_source.dart';
import '../widgets/book_card.dart';
import '../widgets/empty_state.dart';

/// 发现页：小说列表，分页加载、下拉刷新。
class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key});

  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  final _source = DemoBookSource.instance;
  final _scrollController = ScrollController();

  final List<Book> _books = [];
  int _page = 1;
  bool _loading = false;
  bool _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadMore();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _source.discover(page: _page, pageSize: 4);
      if (!mounted) return;
      setState(() {
        _books.addAll(items);
        _page++;
        _hasMore = items.isNotEmpty;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '加载失败，请下拉重试');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _books.clear();
      _page = 1;
      _hasMore = true;
    });
    await _loadMore();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('发现'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: '搜索',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.search),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_books.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_books.isEmpty && _error != null) {
      return ListView(
        children: [EmptyState(icon: Icons.error_outline, title: _error!)],
      );
    }
    if (_books.isEmpty) {
      return ListView(
        children: [
          EmptyState(
            icon: Icons.menu_book,
            title: '这里还没有书',
            subtitle: '演示书源为空时会出现这个提示',
          ),
        ],
      );
    }
    return ListView.separated(
      controller: _scrollController,
      itemCount: _books.length + 1,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        if (index == _books.length) {
          if (_loading) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: Text(
                _hasMore ? '' : '没有更多了',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          );
        }
        final book = _books[index];
        return BookCard(
          book: book,
          onTap: () => Navigator.pushNamed(
            context,
            AppRoutes.detail,
            arguments: book.id,
          ),
        );
      },
    );
  }
}
