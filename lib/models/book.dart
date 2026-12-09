/// 小说基本信息。
class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    this.coverUrl,
    required this.intro,
    required this.status,
    this.tags = const [],
    this.wordCount = 0,
    this.chapterCount = 0,
    this.latestChapterTitle,
  });

  /// 书源内的唯一标识。
  final String id;
  final String title;
  final String author;

  /// 封面地址，可为空（为空时界面显示占位图）。
  final String? coverUrl;
  final String intro;

  /// 如：连载中 / 已完结。
  final String status;
  final List<String> tags;

  /// 字数、章节数。
  final int wordCount;
  final int chapterCount;
  final String? latestChapterTitle;
}

/// 单个章节。
class Chapter {
  const Chapter({
    required this.id,
    required this.bookId,
    required this.title,
    required this.index,
  });

  final String id;
  final String bookId;
  final String title;

  /// 从 0 开始的章节序号。
  final int index;
}

/// 详情页聚合数据：书 + 章节列表。
class BookDetail {
  const BookDetail({required this.book, required this.chapters});

  final Book book;
  final List<Chapter> chapters;
}
