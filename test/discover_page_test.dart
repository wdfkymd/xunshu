import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:xunshu/models/book.dart';
import 'package:xunshu/pages/discover_page.dart';
import 'package:xunshu/services/book_source.dart';
import 'package:xunshu/state/source_provider.dart';

/// 25 本书的假书源：按页切片，验证发现页的分页行为。
class _FakeBookSource implements BookSource {
  _FakeBookSource(this.books);

  final List<Book> books;

  @override
  String get name => '测试书源';

  @override
  Future<List<Book>> discover({int page = 1, int pageSize = 20}) async {
    final start = (page - 1) * pageSize;
    if (start >= books.length) return <Book>[];
    final end = (start + pageSize).clamp(0, books.length);
    return books.sublist(start, end);
  }

  @override
  Future<List<Book>> search(String keyword) async => <Book>[];

  @override
  Future<BookDetail> getDetail(String bookId) =>
      throw UnimplementedError();

  @override
  Future<List<Chapter>> getChapters(String bookId) async => <Chapter>[];

  @override
  Future<String> getChapterContent(String bookId, String chapterId) async =>
      '';
}

/// 一请求就报错的书源：验证它不拖累其他源。
class _FailingBookSource implements BookSource {
  @override
  String get name => '故障书源';

  @override
  Future<List<Book>> discover({int page = 1, int pageSize = 20}) async {
    throw Exception('boom');
  }

  @override
  Future<List<Book>> search(String keyword) async {
    throw Exception('boom');
  }

  @override
  Future<BookDetail> getDetail(String bookId) =>
      throw UnimplementedError();

  @override
  Future<List<Chapter>> getChapters(String bookId) async {
    throw Exception('boom');
  }

  @override
  Future<String> getChapterContent(String bookId, String chapterId) async {
    throw Exception('boom');
  }
}

/// 只覆盖发现页用到的三个 getter，其余逻辑沿用真实 SourceProvider。
class _FakeSourceProvider extends SourceProvider {
  _FakeSourceProvider(this._sources);

  final List<BookSource> _sources;

  @override
  List<BookSource> get activeSources => _sources;

  @override
  bool get loaded => true;

  @override
  String get activeSignature => 'fake';
}

Book _book(int i) => Book(
      id: 'fake-$i',
      title: '测试书 $i',
      author: '作者 $i',
      intro: '简介 $i',
      status: '连载中',
    );

void main() {
  testWidgets('发现页每页加载 10 本，滑到底部翻页继续出书', (tester) async {
    // 加高视口：第一页的 10 本不用滚动就能全部渲染出来。
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<SourceProvider>.value(
          value: _FakeSourceProvider(
              [_FakeBookSource(List.generate(25, _book))]),
          child: const DiscoverPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 第一页就是 10 本：第 10 本在，第 11 本还没加载。
    expect(find.text('测试书 9'), findsOneWidget);
    expect(find.text('测试书 10'), findsNothing);

    // 恢复正常视口，滑到底部翻页：第 2、3 页继续出书。
    tester.view.physicalSize = const Size(800, 600);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('测试书 24'), 500);
    expect(find.text('测试书 24'), findsOneWidget);

    // 再滑一次触发第 4 页（空），到底显示“没有更多了”。
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('没有更多了'), 500);
    expect(find.text('没有更多了'), findsOneWidget);
  });

  testWidgets('一个书源报错时其他书源的书照常显示', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<SourceProvider>.value(
          value: _FakeSourceProvider([
            _FailingBookSource(),
            _FakeBookSource(List.generate(3, _book)),
          ]),
          child: const DiscoverPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('测试书 0'), findsOneWidget);
    expect(find.text('测试书 2'), findsOneWidget);
    expect(find.text('加载失败，请下拉重试'), findsNothing);
  });

  testWidgets('所有书源都报错时显示加载失败', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<SourceProvider>.value(
          value: _FakeSourceProvider([_FailingBookSource()]),
          child: const DiscoverPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('加载失败，请下拉重试'), findsOneWidget);
  });
}
