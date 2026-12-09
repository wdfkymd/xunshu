import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../routes.dart';
import '../services/book_source.dart';
import '../state/source_provider.dart';
import '../widgets/book_card.dart';
import '../widgets/empty_state.dart';

/// 发现页：小说列表，分页加载、下拉刷新。
///
/// 只汇总当前已启用的书源；书源启用状态变化时自动重新加载。
class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key});

  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  final _scrollController = ScrollController();

  final List<Book> _books = [];
  int _page = 1;
  /// 每页向每个书源请求的数量：第一屏就要够多（之前是 4，本太少）。
  static const int _pageSize = 10;
  bool _loading = false;
  bool _hasMore = true;
  String? _error;

  /// 加载代次：书源变化导致重新加载时，让旧的在途请求作废。
  int _generation = 0;

  /// 上次加载时启用书源的签名。
  String _lastSignature = '';

  /// 是否已经按实际书源状态加载过一次。
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _lastSignature = context.read<SourceProvider>().activeSignature;
    // 本地存储里的书源启用状态还没读完时，先不加载；
    // 等 build 里看到 loaded 为真再按实际状态加载，避免用默认状态白跑一次网络。
    if (context.read<SourceProvider>().loaded) {
      _started = true;
      _loadMore();
    }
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
    final generation = _generation;
    final sources =
        context.read<SourceProvider>().activeSources;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = <Book>[];
      var anyError = false;
      for (final BookSource source in sources) {
        try {
          items.addAll(
            await source.discover(page: _page, pageSize: _pageSize),
          );
        } catch (_) {
          // 单个书源挂了不拖累其他源：跳过它，本页继续汇总其余源的数据。
          anyError = true;
        }
      }
      if (!mounted || generation != _generation) return;
      setState(() {
        _books.addAll(items);
        _page++;
        // 只有全部源都正常返回空时才算到底；有源报错时保留翻页，
        // 让用户滑到底部或下拉时可以重试。
        _hasMore = items.isNotEmpty || anyError;
        if (items.isEmpty && anyError) {
          _error = '加载失败，请下拉重试';
        }
      });
    } catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() => _error = '加载失败，请下拉重试');
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _refresh() async {
    _generation++;
    setState(() {
      _books.clear();
      _page = 1;
      _hasMore = true;
      _loading = false;
    });
    await _loadMore();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SourceProvider>();
    final signature = provider.activeSignature;
    if (provider.loaded && (!_started || signature != _lastSignature)) {
      _lastSignature = signature;
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refresh();
      });
    }
    final hasActiveSource = provider.activeSources.isNotEmpty;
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
        child: _buildBody(hasActiveSource),
      ),
    );
  }

  Widget _buildBody(bool hasActiveSource) {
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
            subtitle: hasActiveSource
                ? '书源暂时没有内容，下拉刷新试试'
                : '没有启用的书源，去“我的 - 书源管理”里启用一个吧',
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
