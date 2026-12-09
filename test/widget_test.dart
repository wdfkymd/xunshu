import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xunshu/main.dart';
import 'package:xunshu/state/source_provider.dart';

void main() {
  setUp(() {
    // 小部件测试不联网：爱丽丝书屋在测试里禁用，
    // 这样发现页不会真的去请求站内接口。
    SharedPreferences.setMockInitialValues({
      'xunshu.sources.v1': jsonEncode({
        'aliceEnabled': false,
        'custom': [],
      }),
    });
  });

  testWidgets('应用启动后显示发现页', (tester) async {
    await tester.pumpWidget(const AppRoot());
    await tester.pumpAndSettle();
    expect(find.text('发现'), findsWidgets);
    expect(find.text('书架'), findsOneWidget);
    expect(find.text('我的'), findsOneWidget);
    // 没有启用书源，发现页显示空状态。
    expect(find.text('这里还没有书'), findsOneWidget);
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

  testWidgets('书源管理页列出内置书源', (tester) async {
    await tester.pumpWidget(const AppRoot());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person));
    await tester.pumpAndSettle();
    await tester.tap(find.text('书源管理'));
    await tester.pumpAndSettle();
    expect(find.text('书源管理'), findsWidgets);
    expect(find.text('爱丽丝书屋'), findsOneWidget);
    expect(find.text('演示书源'), findsNothing);
    expect(find.byType(Switch), findsOneWidget);
  });

  testWidgets('没有启用书源时发现页提示去书源管理启用', (tester) async {
    await tester.pumpWidget(const AppRoot());
    await tester.pumpAndSettle();
    expect(find.text('这里还没有书'), findsOneWidget);
    expect(
      find.text('没有启用的书源，去“我的 - 书源管理”里启用一个吧'),
      findsOneWidget,
    );
  });

  test('书源增删改与启用状态持久化', () async {
    // 本用例测默认值：内置书源只有爱丽丝书屋，且启用。
    SharedPreferences.setMockInitialValues({
      'xunshu.sources.v1': jsonEncode({
        'aliceEnabled': true,
        'custom': [],
      }),
    });
    final provider = SourceProvider();
    await provider.load();
    expect(provider.totalCount, 1);
    expect(provider.aliceSource.enabled, isTrue);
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

    // 禁用爱丽丝书屋后，没有可用的数据源。
    await provider.setEnabled(SourceProvider.aliceId, false);
    expect(provider.activeSources, isEmpty);

    // 重新加载，应从本地存储恢复。
    final reloaded = SourceProvider();
    await reloaded.load();
    expect(reloaded.totalCount, 2);
    expect(reloaded.aliceSource.enabled, isFalse);
    expect(reloaded.customSources.first.name, '测试源改名');

    // 内置书源不能删除；自定义书源可以删除。
    await reloaded.removeSource(SourceProvider.aliceId);
    expect(reloaded.totalCount, 2);
    await reloaded.removeSource(customId);
    expect(reloaded.totalCount, 1);
  });
}
