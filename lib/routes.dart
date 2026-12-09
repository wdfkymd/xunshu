import 'package:material_ui/material_ui.dart';

import 'pages/about_page.dart';
import 'pages/detail_page.dart';
import 'pages/home_page.dart';
import 'pages/reader_page.dart';
import 'pages/search_page.dart';
import 'pages/source_manage_page.dart';

/// 阅读页路由参数。
class ReaderArgs {
  const ReaderArgs({required this.bookId, this.chapterIndex = 0});

  final String bookId;
  final int chapterIndex;
}

/// 集中管理路由名与路由生成。
class AppRoutes {
  static const String home = '/';
  static const String search = '/search';
  static const String detail = '/detail';
  static const String reader = '/reader';
  static const String about = '/about';
  static const String sourceManage = '/source-manage';

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case home:
        return MaterialPageRoute(
          builder: (_) => const HomePage(),
          settings: settings,
        );
      case search:
        return MaterialPageRoute(
          builder: (_) => const SearchPage(),
          settings: settings,
        );
      case detail:
        final bookId = settings.arguments as String;
        return MaterialPageRoute(
          builder: (_) => DetailPage(bookId: bookId),
          settings: settings,
        );
      case reader:
        final args = settings.arguments as ReaderArgs;
        return MaterialPageRoute(
          builder: (_) => ReaderPage(args: args),
          settings: settings,
        );
      case about:
        return MaterialPageRoute(
          builder: (_) => const AboutPage(),
          settings: settings,
        );
      case sourceManage:
        return MaterialPageRoute(
          builder: (_) => const SourceManagePage(),
          settings: settings,
        );
      default:
        return MaterialPageRoute(
          builder: (_) => const HomePage(),
          settings: settings,
        );
    }
  }
}
