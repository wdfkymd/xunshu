# 寻书 xunshu

通用的小说阅读器 App（Flutter）。当前为**第三阶段**：目录结构、路由、
主题切换与各页面骨架已就绪，书源管理已实现，**已接入真实书源：爱丽丝书屋**，
发现与搜索能返回真实数据，详情与正文真实可用。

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
│   ├── demo_source.dart # 本地演示书源（写死的示例书，仅跑通界面）
│   ├── source_rule.dart # 书源规则解析（JSON 规则 + 字段取值表达式）
│   ├── rule_book_source.dart # 规则驱动的书源实现（JSON 接口 + 镜像 fallback）
│   └── alicesw_loader.dart # 爱丽丝书屋规则加载（GitHub raw + 内置副本）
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
sources/
└── alicesw.json         # 爱丽丝书屋的书源规则（GitHub 上也放同一份）
tool/
└── check_alicesw.dart   # 爱丽丝书屋实测脚本（dart run tool/check_alicesw.dart）
```

## 状态管理：Provider

选用 `provider`（ChangeNotifier 方案），理由：

- 轻量：只依赖一个维护良好的常用包，不引入代码生成；
- 够用：当前状态只有主题（后续书架、阅读进度同样用 ChangeNotifier 承载）；
- 好换：如果以后状态复杂了，迁移到 Riverpod/Bloc 的成本低，
  因为页面只依赖 `ChangeNotifier` 暴露的状态，不直接碰具体实现。

## 书源设计：通用可插拔接口 + 规则驱动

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

- `DemoBookSource`：本地写死的 6 本示例书，不联网。
- `RuleBookSource`：按 `SourceRule`（JSON）描述的接口取数。
  规则里写清站源地址（多个镜像域名按顺序 fallback）、请求节流、
  各接口的 URL 模板与 JSON 字段映射；新书源 = 写一份新规则 JSON，
  不用改页面代码。

### 爱丽丝书屋（ALICESW.COM）

- 规则文件：`sources/alicesw.json`，与 GitHub 上的同一份文件一致。
- 加载方式：App 启动时先从
  `https://raw.githubusercontent.com/wdfkymd/xunshu/main/sources/alicesw.json`
  拉最新版，失败时用打包进 App 的内置副本。
- 探查结论（2026-12-09 实测）：站内是 Next.js 应用，对外有同源 JSON 接口
  `/api/v1`，无需登录即可访问；发现用 `/books`（按最近更新排序），
  搜索用 `/search/books?q=…`，详情用 `/books/{id}`，
  章节目录用 `/books/{id}/chapters`（一次返回全部章节），
  正文用 `/chapters/{chapterId}`（返回纯文本段落）。
  注意站内用两套 id：`/books/` 网址里的是 `book_no`，
  接口用的内部 `id`；App 内书 id 一律用内部 id 并加 `alicesw:` 前缀。
- 详情页的章节列表在网页上只渲染前 10 章、其余要点“展开”，
  所以不要用 HTML 解析章节，接口一次返回全量目录。
- 站内作品多带 R18 标识（含成人内容），书源简介与书籍标签里如实标注；
  付费章节接口返回 `can_read: false` 时正文显示购买提示，不硬取。
- 正文清洗：去 HTML 标签、去零宽字符、去多余空行。

### 再接一个书源

1. 在 `sources/` 下写一份规则 JSON（照 `alicesw.json` 的字段抄）；
2. 在 `SourceProvider` 里注册为内置书源（或走“书源管理”页添加）；
3. 跑 `dart run tool/check_xxx.dart` 验证发现 / 搜索 / 详情 / 正文。

## 后续开发计划

1. **书架存储**：shared_preferences 或本地数据库保存收藏，详情页“加入书架”生效。
2. **书源管理**：✅ 已完成——书源列表、启用/禁用、添加/编辑/删除自定义书源，状态本地持久化；自定义书源目前只做登记与启用管理，解析规则以后再接。
3. **真实书源接入**：✅ 已完成——爱丽丝书屋（规则驱动，见上）。
4. **阅读器完善**：阅读进度保存与恢复、夜间模式细节、章节缓存。
5. **主题持久化**：主题选择保存到本地，下次启动恢复。
6. **封面加载**：✅ 已完成——真实封面图加载与占位、失败兜底。

## 开发

```bash
flutter pub get
flutter analyze
flutter test
dart run tool/check_alicesw.dart   # 爱丽丝书屋实测（需联网）
flutter build apk --debug   # 产物：build/app/outputs/flutter-apk/app-debug.apk
```

包名：`com.wdfkymd.xunshu`

> 说明：本项目使用 Flutter 3.50，`package:flutter/material.dart` 已被废弃，
> 代码统一改用 `package:material_ui/material_ui.dart`（模板自带的依赖，API 与原 Material 库一致）。
