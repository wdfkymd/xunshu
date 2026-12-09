# 寻书 xunshu

通用的小说阅读器 App（Flutter）。当前为**第二阶段**：目录结构、路由、
主题切换与各页面骨架已就绪，书源管理已实现，界面用本地演示数据跑通，尚未接入真实书源。

## 目录结构

```
lib/
├── main.dart            # 入口：挂载 Provider 与 MaterialApp
├── routes.dart          # 路由名 + onGenerateRoute（含阅读页参数）
├── theme/
│   └── app_theme.dart   # 浅色 / 深色 ThemeData（种子色集中管理）
├── state/
│   ├── theme_provider.dart  # 主题状态（ChangeNotifier）
│   └── source_provider.dart  # 书源管理状态 + 本地持久化
├── models/
│   ├── book.dart        # Book / Chapter / BookDetail
│   └── book_source_info.dart # 书源信息（名称/简介/地址/启用）
├── services/
│   ├── book_source.dart # 书源抽象接口（核心设计，见下）
│   └── demo_source.dart # 本地演示书源（写死的示例书，仅跑通界面）
├── pages/
│   ├── home_page.dart      # 底部导航：发现 / 书架 / 我的
│   ├── discover_page.dart  # 发现：列表、分页加载、下拉刷新
│   ├── search_page.dart    # 搜索：按书名或作者
│   ├── detail_page.dart    # 详情：封面、简介、章节列表
│   ├── reader_page.dart    # 阅读器：正文、字号调节、上下章
│   ├── bookshelf_page.dart # 书架（占位，存储未实现）
│   ├── settings_page.dart  # 我的：外观 / 书源 / 应用分组
│   ├── source_manage_page.dart # 书源管理：列表、启用、增删改
│   └── about_page.dart     # 关于
└── widgets/
    ├── book_card.dart   # 书籍卡片
    └── empty_state.dart # 空状态占位
```

## 状态管理：Provider

选用 `provider`（ChangeNotifier 方案），理由：

- 轻量：只依赖一个维护良好的常用包，不引入代码生成；
- 够用：当前状态只有主题（后续书架、阅读进度同样用 ChangeNotifier 承载）；
- 好换：如果以后状态复杂了，迁移到 Riverpod/Bloc 的成本低，
  因为页面只依赖 `ChangeNotifier` 暴露的状态，不直接碰具体实现。

## 书源设计：通用可插拔接口

界面只依赖 `lib/services/book_source.dart` 中的 `BookSource` 抽象类：

```dart
abstract class BookSource {
  String get name;
  Future<List<Book>> discover({int page = 1, int pageSize = 20});
  Future<List<Book>> search(String keyword);
  Future<BookDetail> getDetail(String bookId);
  Future<List<Chapter>> getChapters(String bookId);
  Future<String> getChapterContent(String bookId, String chapterId);
}
```

- 当前实现只有 `DemoBookSource`（本地写死的 6 本示例书，不联网）。
- 接入真实书源时：新建一个实现 `BookSource` 的类，把 `DemoBookSource.instance`
  的引用点换成新实现即可，页面代码不用改。
- 接哪个真实书源由用户以后再定，本仓库不绑定任何具体网站。

## 后续开发计划

1. **书架存储**：shared_preferences 或本地数据库保存收藏，详情页“加入书架”生效。
2. **书源管理**：✅ 已完成——书源列表、启用/禁用、添加/编辑/删除自定义书源，状态本地持久化；自定义书源目前只做登记与启用管理，解析规则以后再接。
3. **真实书源接入**：按用户选定的书源实现 `BookSource`，含请求节流与异常处理。
4. **阅读器完善**：阅读进度保存与恢复、夜间模式细节、章节缓存。
5. **主题持久化**：主题选择保存到本地，下次启动恢复。
6. **封面加载**：真实封面图加载与占位、失败兜底。

## 开发

```bash
flutter pub get
flutter analyze
flutter build apk --debug   # 产物：build/app/outputs/flutter-apk/app-debug.apk
```

包名：`com.wdfkymd.xunshu`

> 说明：本项目使用 Flutter 3.50，`package:flutter/material.dart` 已被废弃，
> 代码统一改用 `package:material_ui/material_ui.dart`（模板自带的依赖，API 与原 Material 库一致）。
