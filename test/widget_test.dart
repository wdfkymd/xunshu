import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xunshu/main.dart';
import 'package:xunshu/state/source_provider.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('应用启动后显示发现页', (tester) async {
    await tester.pumpWidget(const AppRoot());
    await tester.pumpAndSettle();
    expect(find.text('发现'), findsWidgets);
    expect(find.text('书架'), findsOneWidget);
    expect(find.text('我的'), findsOneWidget);
    // 演示书源默认启用，发现页应有书。
    expect(find.text('山间小站'), findsOneWidget);
  });

  testWidgets('我的页分组里有书源管理入口', (tester) async {
    await tester.pumpWidget(const AppRoot());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person));
    await tester.pumpAndSettle();
    expect(find.text('外观'), findsOneWidget);
    expect(find.text('书源'), findsOneWidget);
    expect(find.text('书源管理'), findsOneWidget);
    expect(find.text('应用'), findsOneWidget);
    expect(find.text('关于寻书'), findsOneWidget);
  });

  testWidgets('书源管理页列出演示书源', (tester) async {
    await tester.pumpWidget(const AppRoot());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person));
    await tester.pumpAndSettle();
    await tester.tap(find.text('书源管理'));
    await tester.pumpAndSettle();
    expect(find.text('书源管理'), findsWidgets);
    expect(find.text('演示书源'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
  });

  testWidgets('禁用演示书源后发现页变空，重新启用后恢复', (tester) async {
    await tester.pumpWidget(const AppRoot());
    await tester.pumpAndSettle();
    expect(find.text('山间小站'), findsOneWidget);

    // 去书源管理页关掉演示书源。
    await tester.tap(find.byIcon(Icons.person));
    await tester.pumpAndSettle();
    await tester.tap(find.text('书源管理'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    // 返回主页再切到发现页，内容应消失。
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.explore));
    await tester.pumpAndSettle();
    expect(find.text('这里还没有书'), findsOneWidget);
    expect(find.text('山间小站'), findsNothing);

    // 再去启用，内容应恢复。
    await tester.tap(find.byIcon(Icons.person));
    await tester.pumpAndSettle();
    await tester.tap(find.text('书源管理'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.explore));
    await tester.pumpAndSettle();
    expect(find.text('山间小站'), findsOneWidget);
  });

  test('书源增删改与启用状态持久化', () async {
    final provider = SourceProvider();
    await provider.load();
    expect(provider.totalCount, 1);
    expect(provider.demoSource.enabled, isTrue);
    expect(provider.activeSources.length, 1);

    await provider.addSource(
      name: '测试源',
      intro: '简介',
      baseUrl: 'https://example.com',
    );
    expect(provider.totalCount, 2);
    expect(provider.enabledCount, 2);
    final customId = provider.customSources.first.id;

    await provider.updateSource(
      customId,
      name: '测试源改名',
      intro: '新简介',
      baseUrl: 'https://example.org',
    );
    expect(provider.customSources.first.name, '测试源改名');

    // 禁用演示书源后，没有可用的数据源。
    await provider.setEnabled(SourceProvider.demoId, false);
    expect(provider.activeSources, isEmpty);

    // 重新加载，应从本地存储恢复。
    final reloaded = SourceProvider();
    await reloaded.load();
    expect(reloaded.totalCount, 2);
    expect(reloaded.demoSource.enabled, isFalse);
    expect(reloaded.customSources.first.name, '测试源改名');

    // 内置书源不能删除；自定义书源可以删除。
    await reloaded.removeSource(SourceProvider.demoId);
    expect(reloaded.totalCount, 2);
    await reloaded.removeSource(customId);
    expect(reloaded.totalCount, 1);
  });
}
