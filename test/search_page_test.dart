import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:xunshu/models/book.dart';
import 'package:xunshu/pages/search_page.dart';
import 'package:xunshu/services/book_source.dart';
import 'package:xunshu/state/source_provider.dart';

/// 按标题包含关键词过滤的假书源。
class _FakeBookSource implements BookSource {
  _FakeBookSource(this.books);

  final List<Book> books;

  @override
  String get name => '测试书源';

  @override
  Future<List<Book>> discover({int page = 1, int pageSize = 20}) async =>
      <Book>[];

  @override
  Future<List<Book>> search(String keyword) async =>
      books.where((b) => b.title.contains(keyword)).toList();

  @override
  Future<BookDetail> getDetail(String bookId) =>
      throw UnimplementedError();

  @override
  Future<List<Chapter>> getChapters(String bookId) async => <Chapter>[];

  @override
  Future<String> getChapterContent(String bookId, String chapterId) async =>
      '';
}

/// 一搜就报错的书源：验证它不拖累其他源。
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

/// 只覆盖搜索页用到的三个 getter，其余逻辑沿用真实 SourceProvider。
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

Future<void> _pumpSearch(
  WidgetTester tester,
  List<BookSource> sources,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: ChangeNotifierProvider<SourceProvider>.value(
        value: _FakeSourceProvider(sources),
        child: const SearchPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _submit(WidgetTester tester, String keyword) async {
  await tester.enterText(find.byType(TextField), keyword);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('正常搜索返回匹配的结果', (tester) async {
    await _pumpSearch(
      tester,
      [_FakeBookSource(List.generate(3, _book))],
    );
    await _submit(tester, '测试书 1');

    // 关键词还留在输入框里，断言时限定在结果列表里找，避免和输入框撞上。
    final listView = find.byType(ListView);
    expect(
      find.descendant(of: listView, matching: find.text('测试书 1')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: listView, matching: find.text('测试书 0')),
      findsNothing,
    );
    expect(find.text('部分书源搜索失败，仅显示已搜到的结果'), findsNothing);
  });

  testWidgets('一个书源报错时其他书源的搜索结果照常显示', (tester) async {
    await _pumpSearch(
      tester,
      [
        _FailingBookSource(),
        _FakeBookSource(List.generate(3, _book)),
      ],
    );
    await _submit(tester, '测试书');

    expect(find.text('测试书 0'), findsOneWidget);
    expect(find.text('测试书 2'), findsOneWidget);
    expect(find.text('部分书源搜索失败，仅显示已搜到的结果'), findsOneWidget);
    expect(find.text('搜索失败，请重试'), findsNothing);
  });

  testWidgets('所有书源都报错时显示搜索失败', (tester) async {
    await _pumpSearch(tester, [_FailingBookSource()]);
    await _submit(tester, '测试书');

    expect(find.text('搜索失败，请重试'), findsOneWidget);
    expect(find.text('测试书 0'), findsNothing);
  });
}
