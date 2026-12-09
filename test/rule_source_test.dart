import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:xunshu/services/rule_book_source.dart';
import 'package:xunshu/services/source_rule.dart';

/// 测试用规则：与 `sources/alicesw.json` 同结构，域名换成测试域名，
/// 节流设为 0，避免测试等待。
const String testRuleJson = '''
{
  "id": "alicesw",
  "name": "爱丽丝书屋",
  "intro": "测试规则",
  "version": 1,
  "remoteUrl": "https://example.com/alicesw.json",
  "baseUrls": ["https://a.example", "https://b.example"],
  "userAgent": "xunshu-test/1.0",
  "throttleMs": 0,
  "requestTimeoutSeconds": 5,
  "api": {
    "basePath": "/api/v1",
    "discover": "/books?sort_by=last_chapter_at&sort_order=desc&page={page}&page_size={pageSize}",
    "discoverListPath": "data.books",
    "search": "/search/books?q={keyword}&page={page}&page_size={pageSize}",
    "searchListPath": "data.items",
    "detail": "/books/{id}",
    "detailPath": "data",
    "chapters": "/books/{id}/chapters",
    "chaptersListPath": "data",
    "chapter": "/chapters/{chapterId}",
    "chapterContentPath": "data.content",
    "chapterCanReadPath": "data.can_read"
  },
  "fields": {
    "bookId": "id",
    "bookTitle": "title",
    "bookAuthor": "original_author|author.pen_name|author_name",
    "bookCover": "cover_url",
    "bookIntro": "synopsis",
    "bookFinished": "is_finished",
    "bookTags": "tags[].name|tags",
    "bookWordCount": "word_count",
    "bookChapterCount": "chapter_count",
    "bookAdult": "is_18plus",
    "chapterId": "chapter_no",
    "chapterTitle": "display_title|title"
  }
}
''';

const String discoverJson = '''
{"code": 200, "data": {"books": [
  {"id": 101, "book_no": 1001, "title": "示例书名", "original_author": "示例作者",
   "cover_url": "/api/v1/media/abc123", "synopsis": "示例简介",
   "word_count": 123456, "chapter_count": 10, "is_18plus": true,
   "tags": [{"name": "标签一"}, {"name": "标签二"}]},
  {"id": 102, "book_no": 1002, "title": "第二本书", "original_author": "另一作者",
   "cover_url": "https://cdn.example.com/cover.jpg", "synopsis": "第二本简介",
   "word_count": 5000, "chapter_count": 3, "is_18plus": false,
   "tags": ["标签三"]}
], "total": 2, "page": 1, "page_size": 20, "total_pages": 1}}
''';

const String searchJson = '''
{"code": 0, "data": {"items": [
  {"id": 201, "book_no": 2001, "title": "搜索到的书", "author_name": "搜索作者",
   "cover_url": "/api/v1/media/def456", "synopsis": "搜索简介",
   "word_count": 80000, "chapter_count": 5, "is_finished": true,
   "tags": ["搜索标签"]}
], "total": 1, "page": 1, "page_size": 20, "total_pages": 1}}
''';

const String detailJson = '''
{"code": 200, "data": {
  "id": 101, "book_no": 1001, "title": "示例书名",
  "author": {"pen_name": "笔名作者"},
  "cover_url": "/api/v1/media/abc123", "synopsis": "示例简介",
  "word_count": 123456, "chapter_count": 2, "status": "published",
  "tags": [{"name": "标签一"}]
}}
''';

const String chaptersJson = '''
{"code": 200, "data": [
  {"chapter_no": 9001, "display_title": "第 1 章 开篇", "title": "开篇", "word_count": 1000},
  {"chapter_no": 9002, "display_title": "第 2 章 继续", "title": "继续", "word_count": 2000}
]}
''';

const String chapterJson = '''
{"code": 200, "data": {"can_read": true,
  "chapter": {"chapter_no": 9001},
  "content": "第一段正文。\\u200b\\u200c\\n第二段正文。\\n\\n第三段正文。",
  "prev_chapter_no": null, "next_chapter_no": 9002}}
''';

const String paidChapterJson = '''
{"code": 200, "data": {"can_read": false,
  "chapter": {"chapter_no": 9003}, "content": "",
  "prev_chapter_no": 9002, "next_chapter_no": null}}
''';

/// 按请求路径返回固定 JSON 的 MockClient。
MockClient jsonClient(Map<String, http.Response> routes) {
  return MockClient((request) async {
    final path = request.url.path;
    final response = routes[path];
    if (response != null) return response;
    return http.Response('{"code": 404, "message": "not found"}', 404);
  });
}

http.Response ok(String body) => http.Response(
      body,
      200,
      headers: {'content-type': 'application/json'},
    );

void main() {
  group('SourceRule', () {
    test('解析合法规则', () {
      final rule = SourceRule.fromJsonString(testRuleJson);
      expect(rule.id, 'alicesw');
      expect(rule.baseUrls, ['https://a.example', 'https://b.example']);
      expect(rule.throttleMs, 0);
      expect(
        rule.fillUrl(rule.searchUrl, {
          'keyword': 'test',
          'page': '1',
          'pageSize': '20',
        }),
        '/search/books?q=test&page=1&page_size=20',
      );
    });

    test('缺少必填字段时抛 FormatException', () {
      expect(
        () => SourceRule.fromJsonString('{"id": "x"}'),
        throwsFormatException,
      );
      expect(
        () => SourceRule.fromJsonString('{"id": "x", "name": "y"}'),
        throwsFormatException,
      );
    });
  });

  group('resolveJsonField', () {
    test('点号路径、备选、数组投影', () {
      final json = {
        'data': {
          'items': [
            {'name': '甲'},
            {'name': '乙'},
          ],
          'author': {'pen_name': '笔名'},
        },
        'tags': ['甲', '乙'],
      };
      expect(resolveJsonField(json, 'data.author.pen_name'), '笔名');
      expect(resolveJsonField(json, 'missing|data.author.pen_name'), '笔名');
      expect(resolveJsonField(json, 'data.items[].name'), ['甲', '乙']);
      expect(resolveJsonField(json, 'tags[].name|tags'), ['甲', '乙']);
      expect(resolveJsonField(json, 'no.such.field'), isNull);
    });
  });

  group('RuleBookSource', () {
    late SourceRule rule;

    setUp(() {
      rule = SourceRule.fromJsonString(testRuleJson);
    });

    RuleBookSource sourceWith(MockClient client) {
      return RuleBookSource(ruleLoader: () async => rule, client: client);
    }

    test('发现页返回书列表，id 带前缀，R18 打标签', () async {
      final source = sourceWith(jsonClient({
        '/api/v1/books': ok(discoverJson),
      }));
      final books = await source.discover(page: 1, pageSize: 20);
      expect(books.length, 2);
      expect(books[0].id, 'alicesw:101');
      expect(books[0].title, '示例书名');
      expect(books[0].author, '示例作者');
      expect(books[0].coverUrl, 'https://a.example/api/v1/media/abc123');
      expect(books[0].tags, contains('R18'));
      expect(books[0].status, '连载中');
      // 第二本：绝对封面地址直接用，字符串标签照原样保留。
      expect(books[1].coverUrl, 'https://cdn.example.com/cover.jpg');
      expect(books[1].tags, ['标签三']);
      expect(books[1].tags, isNot(contains('R18')));
    });

    test('搜索返回真实结构的结果，已完结状态正确', () async {
      final source = sourceWith(jsonClient({
        '/api/v1/search/books': ok(searchJson),
      }));
      final books = await source.search('示例');
      expect(books.length, 1);
      expect(books[0].id, 'alicesw:201');
      expect(books[0].title, '搜索到的书');
      expect(books[0].author, '搜索作者');
      expect(books[0].status, '已完结');
    });

    test('搜索空关键词不发请求', () async {
      var called = false;
      final client = MockClient((_) async {
        called = true;
        return ok(searchJson);
      });
      final source = sourceWith(client);
      expect(await source.search('   '), isEmpty);
      expect(called, isFalse);
    });

    test('详情返回书与章节列表', () async {
      final source = sourceWith(jsonClient({
        '/api/v1/books/101': ok(detailJson),
        '/api/v1/books/101/chapters': ok(chaptersJson),
      }));
      final detail = await source.getDetail('alicesw:101');
      expect(detail.book.title, '示例书名');
      // 详情接口的作者是嵌套对象 pen_name。
      expect(detail.book.author, '笔名作者');
      expect(detail.book.chapterCount, 2);
      expect(detail.book.latestChapterTitle, '第 2 章 继续');
      expect(detail.chapters.length, 2);
      expect(detail.chapters[0].id, '9001');
      expect(detail.chapters[0].title, '第 1 章 开篇');
      expect(detail.chapters[1].index, 1);
    });

    test('正文清洗：去零宽字符、空行合并为段落', () async {
      final source = sourceWith(jsonClient({
        '/api/v1/chapters/9001': ok(chapterJson),
      }));
      final content =
          await source.getChapterContent('alicesw:101', '9001');
      expect(content.contains('\u200b'), isFalse);
      expect(content.contains('\u200c'), isFalse);
      expect(content, '第一段正文。\n\n第二段正文。\n\n第三段正文。');
    });

    test('付费章节返回提示文案', () async {
      final source = sourceWith(jsonClient({
        '/api/v1/chapters/9003': ok(paidChapterJson),
      }));
      final content =
          await source.getChapterContent('alicesw:101', '9003');
      expect(content, contains('付费'));
    });

    test('第一个镜像失败时自动换下一个', () async {
      final client = MockClient((request) async {
        if (request.url.host == 'a.example') {
          return http.Response('error', 500);
        }
        return ok(discoverJson);
      });
      final source = sourceWith(client);
      final books = await source.discover(page: 1, pageSize: 20);
      expect(books.length, 2);
      expect(books[0].coverUrl, 'https://b.example/api/v1/media/abc123');
    });

    test('全部镜像失败时抛异常', () async {
      final client = MockClient(
        (_) async => http.Response('error', 500),
      );
      final source = sourceWith(client);
      expect(
        () => source.discover(page: 1),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('cleanChapterText', () {
    test('去 HTML 标签与不可见字符', () {
      const raw = '<p>第一段\u200b</p><p>第二段</p>';
      expect(
        RuleBookSource.cleanChapterText(raw),
        '第一段\n\n第二段',
      );
    });

    test('纯文本只做空行整理', () {
      expect(
        RuleBookSource.cleanChapterText('甲\n\n\n乙\n'),
        '甲\n\n乙',
      );
    });
  });
}
