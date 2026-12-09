import '../models/book.dart';

/// 书源抽象接口：所有真实书源都要实现它。
///
/// 设计原则：
/// - 界面只依赖这个接口，不依赖任何具体网站；
/// - 新书源 = 新建一个实现类并注册进来，不用改页面代码；
/// - 每个方法内部自己负责请求节流与异常处理，对外只抛异常、不崩溃。
abstract class BookSource {
  /// 书源展示名，如“爱丽丝书屋”。
  String get name;

  /// 发现页列表，分页加载。
  Future<List<Book>> discover({int page = 1, int pageSize = 20});

  /// 按关键词搜索，返回匹配的书。
  Future<List<Book>> search(String keyword);

  /// 取一本书的详情（含章节列表）。
  Future<BookDetail> getDetail(String bookId);

  /// 取章节目录。
  Future<List<Chapter>> getChapters(String bookId);

  /// 取某一章的正文（纯文本，段落用换行分隔）。
  Future<String> getChapterContent(String bookId, String chapterId);
}
