import 'dart:async';
import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../models/book.dart';
import 'book_source.dart';
import 'source_rule.dart';

/// 规则驱动的书源：按 [SourceRule] 描述的 JSON 接口取数。
///
/// - 规则由调用方通过 [ruleLoader] 提供（App 里先拉 GitHub raw，
///   失败用内置副本；测试里直接给写死的规则）；
/// - 规则在构造时就在后台加载，各方法第一次调用时才真正等待它；
/// - 请求按 `throttleMs` 节流，多个镜像域名按顺序 fallback；
/// - 规则加载失败时方法抛异常，不会产生未处理的异步错误。
class RuleBookSource implements BookSource {
  RuleBookSource({
    required Future<SourceRule?> Function() ruleLoader,
    http.Client? client,
    this.idPrefix = aliceIdPrefix,
  })  : _client = client ?? http.Client(),
        _ruleFuture = ruleLoader() {
    // _ruleFuture 恒为正常完成（加载失败时值为 null），不会抛未处理异常。
    unawaited(_ruleFuture.then<void>((_) {}, onError: (_) {}));
  }

  /// 爱丽丝书屋的书 id 前缀：App 内 id 形如 `alicesw:647257`。
  static const String aliceIdPrefix = 'alicesw:';

  final http.Client _client;
  final Future<SourceRule?> _ruleFuture;

  /// 本实现输出的书 id 前缀；详情页据此前缀判断书属于哪个书源。
  final String idPrefix;

  SourceRule? _rule;

  /// 本次会话里已验证可用的镜像域名，优先使用。
  String? _workingBase;

  DateTime? _lastRequestAt;

  @override
  String get name => _rule?.name ?? '爱丽丝书屋';

  Future<SourceRule> _requireRule() async {
    _rule ??= await _ruleFuture;
    final rule = _rule;
    if (rule == null) {
      throw Exception('书源规则加载失败，请检查网络后重试');
    }
    return rule;
  }

  String _stripPrefix(String id) =>
      id.startsWith(idPrefix) ? id.substring(idPrefix.length) : id;

  /// 请求节流：两次请求之间至少间隔规则里的毫秒数。
  Future<void> _throttle(SourceRule rule) async {
    final last = _lastRequestAt;
    if (last != null) {
      final wait =
          rule.throttleMs - DateTime.now().difference(last).inMilliseconds;
      if (wait > 0) {
        await Future.delayed(Duration(milliseconds: wait));
      }
    }
    _lastRequestAt = DateTime.now();
  }

  /// 按顺序尝试各镜像域名，返回第一个成功的 JSON。
  /// 成功指：HTTP 200、body 是 JSON 对象、`code` 为 200 或 0、`data` 非空。
  Future<Map<String, dynamic>> _getJson(SourceRule rule, String path) async {
    final bases = <String>[
      ?_workingBase,
      ...rule.baseUrls.where((b) => b != _workingBase),
    ];
    Object? lastError;
    for (final base in bases) {
      try {
        await _throttle(rule);
        final uri = Uri.parse('$base${rule.apiBasePath}$path');
        final resp = await _client
            .get(uri, headers: {'User-Agent': rule.userAgent})
            .timeout(Duration(seconds: rule.requestTimeoutSeconds));
        if (resp.statusCode != 200) {
          lastError = 'HTTP ${resp.statusCode}';
          continue;
        }
        final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
        if (decoded is! Map<String, dynamic>) {
          lastError = '返回不是 JSON 对象';
          continue;
        }
        final code = decoded['code'];
        if (code != null && code != 200 && code != 0) {
          lastError = decoded['message']?.toString() ?? '接口返回 code=$code';
          continue;
        }
        if (decoded['data'] == null) {
          lastError = '接口返回 data 为空';
          continue;
        }
        _workingBase = base;
        return decoded;
      } catch (e) {
        lastError = e;
        continue;
      }
    }
    throw Exception('请求失败（已尝试 ${bases.length} 个镜像）：$lastError');
  }

  /// 封面地址：站内相对地址补上当前镜像域名，绝对地址直接用。
  String _resolveCover(SourceRule rule, String? cover) {
    if (cover == null || cover.isEmpty) return '';
    if (cover.startsWith('http://') || cover.startsWith('https://')) {
      return cover;
    }
    final base = _workingBase ?? rule.baseUrls.first;
    return cover.startsWith('/') ? '$base$cover' : '$base/$cover';
  }

  Book _bookFromJson(SourceRule rule, Map<String, dynamic> item) {
    final f = rule.fields;
    final id = _str(resolveJsonField(item, f['bookId'] ?? 'id'));
    final title = _str(resolveJsonField(item, f['bookTitle'] ?? 'title'));
    final author =
        _str(resolveJsonField(item, f['bookAuthor'] ?? 'original_author'));
    final cover = _resolveCover(
      rule,
      _strOrNull(resolveJsonField(item, f['bookCover'] ?? 'cover_url')),
    );
    final intro = _str(resolveJsonField(item, f['bookIntro'] ?? 'synopsis'));
    final finished = resolveJsonField(item, f['bookFinished'] ?? 'is_finished');
    final statusRaw = _str(resolveJsonField(item, 'status'));
    // 站内状态映射：completed 或 is_finished 为真 → 已完结；
    // draft → 草稿；其余（published 等）→ 连载中。
    final status = (finished == true || statusRaw == 'completed')
        ? '已完结'
        : statusRaw == 'draft'
            ? '草稿'
            : '连载中';
    final tags = _strList(resolveJsonField(item, f['bookTags'] ?? 'tags'));
    final adult = resolveJsonField(item, f['bookAdult'] ?? 'is_18plus') == true;
    if (adult && !tags.contains('R18')) tags.add('R18');
    return Book(
      id: '$idPrefix$id',
      title: title,
      author: author,
      coverUrl: cover.isEmpty ? null : cover,
      intro: intro,
      status: status,
      tags: tags,
      wordCount: _int(resolveJsonField(item, f['bookWordCount'] ?? 'word_count')),
      chapterCount:
          _int(resolveJsonField(item, f['bookChapterCount'] ?? 'chapter_count')),
    );
  }

  List<Book> _bookListFrom(
    SourceRule rule,
    Map<String, dynamic> decoded,
    String listPath,
  ) {
    final raw = resolveJsonField(decoded, listPath);
    if (raw is! List) return [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map((item) => _bookFromJson(rule, item))
        .where((b) => b.title.isNotEmpty)
        .toList();
  }

  @override
  Future<List<Book>> discover({int page = 1, int pageSize = 20}) async {
    final rule = await _requireRule();
    final path = rule.fillUrl(rule.discoverUrl, {
      'page': '$page',
      'pageSize': '$pageSize',
    });
    final decoded = await _getJson(rule, path);
    return _bookListFrom(rule, decoded, rule.discoverListPath);
  }

  @override
  Future<List<Book>> search(String keyword) async {
    final q = keyword.trim();
    if (q.isEmpty) return [];
    final rule = await _requireRule();
    final path = rule.fillUrl(rule.searchUrl, {
      'keyword': Uri.encodeQueryComponent(q),
      'page': '1',
      'pageSize': '20',
    });
    final decoded = await _getJson(rule, path);
    return _bookListFrom(rule, decoded, rule.searchListPath);
  }

  @override
  Future<BookDetail> getDetail(String bookId) async {
    final rule = await _requireRule();
    final id = _stripPrefix(bookId);
    final decoded = await _getJson(
      rule,
      rule.fillUrl(rule.detailUrl, {'id': id}),
    );
    final detailJson = resolveJsonField(decoded, rule.detailPath);
    if (detailJson is! Map<String, dynamic>) {
      throw Exception('详情解析失败');
    }
    final book = _bookFromJson(rule, detailJson);
    final chapters = await getChapters(bookId);
    final withChapters = Book(
      id: book.id,
      title: book.title,
      author: book.author,
      coverUrl: book.coverUrl,
      intro: book.intro,
      status: book.status,
      tags: book.tags,
      wordCount: book.wordCount,
      chapterCount: chapters.length,
      latestChapterTitle:
          chapters.isEmpty ? null : chapters.last.title,
    );
    return BookDetail(book: withChapters, chapters: chapters);
  }

  @override
  Future<List<Chapter>> getChapters(String bookId) async {
    final rule = await _requireRule();
    final id = _stripPrefix(bookId);
    final decoded = await _getJson(
      rule,
      rule.fillUrl(rule.chaptersUrl, {'id': id}),
    );
    final raw = resolveJsonField(decoded, rule.chaptersListPath);
    if (raw is! List) return [];
    final chapters = <Chapter>[];
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      if (item is! Map<String, dynamic>) continue;
      final chapterId = _str(
        resolveJsonField(item, rule.fields['chapterId'] ?? 'chapter_no'),
      );
      if (chapterId.isEmpty) continue;
      final title = _str(
        resolveJsonField(item, rule.fields['chapterTitle'] ?? 'display_title'),
      );
      chapters.add(Chapter(
        id: chapterId,
        bookId: bookId,
        title: title.isEmpty ? '第 ${i + 1} 章' : title,
        index: i,
      ));
    }
    return chapters;
  }

  @override
  Future<String> getChapterContent(String bookId, String chapterId) async {
    final rule = await _requireRule();
    final decoded = await _getJson(
      rule,
      rule.fillUrl(rule.chapterUrl, {'chapterId': _stripPrefix(chapterId)}),
    );
    final canRead = resolveJsonField(decoded, rule.chapterCanReadPath);
    if (canRead == false) {
      return '本章为付费章节，请在站内购买后阅读。';
    }
    final raw = resolveJsonField(decoded, rule.chapterContentPath);
    return cleanChapterText(_str(raw));
  }

  /// 正文清洗：去 HTML 标签、去不可见字符、去多余空行。
  static String cleanChapterText(String raw) {
    var text = raw;
    if (text.contains('<')) {
      // 先把块级标签边界换成换行，再去标签，否则段落会粘在一起。
      text = text.replaceAll(
        RegExp(r'<br\s*/?>', caseSensitive: false),
        '\n',
      );
      text = text.replaceAll(
        RegExp(r'</(p|div|li|h\d|tr|section|article)>', caseSensitive: false),
        '\n',
      );
      text = html_parser.parse(text).body?.text ?? text;
    }
    // 站内正文常夹带零宽字符（防复制水印），全部去掉。
    const invisible = [
      '\u200b', // 零宽空格
      '\u200c', // 零宽不连字
      '\u200d', // 零宽连字
      '\u2060', // 单词连接符
      '\u2061',
      '\u2062',
      '\u2063',
      '\u2064',
      '\ufeff', // BOM
    ];
    for (final ch in invisible) {
      text = text.replaceAll(ch, '');
    }
    text = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final lines = text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    return lines.join('\n\n');
  }

  static String _str(Object? value, [String fallback = '']) {
    if (value == null) return fallback;
    if (value is String) return value;
    if (value is num || value is bool) return value.toString();
    return fallback;
  }

  static String? _strOrNull(Object? value) {
    if (value == null) return null;
    if (value is String) return value.isEmpty ? null : value;
    if (value is num || value is bool) return value.toString();
    return null;
  }

  static int _int(Object? value, [int fallback = 0]) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static List<String> _strList(Object? value) {
    if (value is! List) return [];
    final out = <String>[];
    for (final element in value) {
      final s = _strOrNull(element);
      if (s != null) out.add(s);
    }
    return out;
  }
}
