import '../models/book.dart';
import 'book_source.dart';

/// 本地演示书源：写死的示例数据，仅用于跑通界面。
///
/// 不联网、不解析任何网站。接真实书源时，新建一个实现
/// [BookSource] 的类替换这里即可，页面代码不用改。
class DemoBookSource implements BookSource {
  @override
  String get name => '演示书源';

  static const List<Book> _books = [
    Book(
      id: 'demo-1',
      title: '山间小站',
      author: '林晚',
      intro: '群山深处有一座小站，列车每天只停靠一次。站长阿远在这里等了十年，只为一个不知会不会回来的人。',
      status: '连载中',
      tags: ['治愈', '日常'],
      wordCount: 128000,
      chapterCount: 42,
      latestChapterTitle: '第42章 雪夜来客',
    ),
    Book(
      id: 'demo-2',
      title: '雾都侦探手记',
      author: '白鹭',
      intro: '雾都的雨下个不停，侦探沈默接手了一桩没有委托人的案子。线索指向三年前那场无人提起的大火。',
      status: '已完结',
      tags: ['悬疑', '推理'],
      wordCount: 560000,
      chapterCount: 128,
      latestChapterTitle: '第128章 尾声',
    ),
    Book(
      id: 'demo-3',
      title: '星渊远航',
      author: '陈默',
      intro: '星渊历 302 年，远航舰“启明号”载着三千名冬眠者出发，目标是四百光年外的那颗蓝星。',
      status: '连载中',
      tags: ['科幻', '星际'],
      wordCount: 342000,
      chapterCount: 86,
      latestChapterTitle: '第86章 跃迁点',
    ),
    Book(
      id: 'demo-4',
      title: '茶馆旧事',
      author: '顾青',
      intro: '老街尽头的茶馆开了五十年，迎来送往无数人。一盏茶的时间，足够讲完一个人的一生。',
      status: '已完结',
      tags: ['年代', '市井'],
      wordCount: 210000,
      chapterCount: 64,
      latestChapterTitle: '第64章 最后一盏茶',
    ),
    Book(
      id: 'demo-5',
      title: '剑下青山',
      author: '陆遥',
      intro: '少年背着一把断剑走出村子，江湖很大，青山很远，他只想找回师父说的那句剑谱口诀。',
      status: '连载中',
      tags: ['武侠', '江湖'],
      wordCount: 489000,
      chapterCount: 155,
      latestChapterTitle: '第155章 青山依旧',
    ),
    Book(
      id: 'demo-6',
      title: '云端菜谱',
      author: '苏小棠',
      intro: '失业大厨回到乡下老宅，意外继承了一本会自己翻页的菜谱。做出的菜，能让人想起最想念的那个人。',
      status: '连载中',
      tags: ['美食', '温馨'],
      wordCount: 96000,
      chapterCount: 30,
      latestChapterTitle: '第30章 番茄鸡蛋面',
    ),
  ];

  /// 当前正在使用的书源实例（演示阶段固定为演示书源）。
  static final DemoBookSource instance = DemoBookSource();

  /// 模拟网络延迟，让加载状态看得见。
  Future<void> _delay() => Future.delayed(
        const Duration(milliseconds: 400),
      );

  @override
  Future<List<Book>> discover({int page = 1, int pageSize = 20}) async {
    await _delay();
    final start = (page - 1) * pageSize;
    if (start >= _books.length) return [];
    final end = (start + pageSize).clamp(0, _books.length);
    return _books.sublist(start, end);
  }

  @override
  Future<List<Book>> search(String keyword) async {
    await _delay();
    final q = keyword.trim();
    if (q.isEmpty) return [];
    return _books
        .where((b) => b.title.contains(q) || b.author.contains(q))
        .toList();
  }

  @override
  Future<BookDetail> getDetail(String bookId) async {
    await _delay();
    final book = _books.firstWhere(
      (b) => b.id == bookId,
      orElse: () => _books.first,
    );
    return BookDetail(book: book, chapters: _chaptersOf(book));
  }

  @override
  Future<List<Chapter>> getChapters(String bookId) async {
    await _delay();
    final book = _books.firstWhere(
      (b) => b.id == bookId,
      orElse: () => _books.first,
    );
    return _chaptersOf(book);
  }

  @override
  Future<String> getChapterContent(String bookId, String chapterId) async {
    await _delay();
    final book = _books.firstWhere(
      (b) => b.id == bookId,
      orElse: () => _books.first,
    );
    final chapter = _chaptersOf(book).firstWhere(
      (c) => c.id == chapterId,
      orElse: () => _chaptersOf(book).first,
    );
    // 演示正文：通用占位段落，接真实书源后由书源返回真正文。
    final paras = <String>[
      '这是《${book.title}》${chapter.title}的演示正文。',
      '演示书源只提供示例文本，用于验证阅读器的排版、字号调节与上下章切换是否正常。',
      '接上真实书源后，这里会显示该章节的真正文内容。',
      '山风穿过竹林，远处传来一声悠长的汽笛。故事还在继续，脚步还没有停下。',
      '演示段落到此为止。下一章，仍是同一条路，风景却会不同。',
    ];
    return paras.join('\n\n');
  }

  List<Chapter> _chaptersOf(Book book) {
    return List.generate(
      book.chapterCount,
      (i) => Chapter(
        id: '${book.id}-ch-$i',
        bookId: book.id,
        title: '第${i + 1}章',
        index: i,
      ),
    );
  }
}
