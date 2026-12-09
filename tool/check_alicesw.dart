// ignore_for_file: avoid_print
// 爱丽丝书屋实测脚本：不依赖 Flutter，用真实网络跑通
// 发现 / 搜索 / 详情 / 章节 / 正文全链路。
//
// 用法（在项目根目录）：dart run tool/check_alicesw.dart
import 'dart:io';

import 'package:xunshu/services/rule_book_source.dart';
import 'package:xunshu/services/source_rule.dart';

Future<void> main() async {
  final raw = await File('sources/alicesw.json').readAsString();
  final rule = SourceRule.fromJsonString(raw);
  final source = RuleBookSource(ruleLoader: () async => rule);

  final books = await source.discover(page: 1, pageSize: 5);
  print('发现页第 1 页：${books.length} 本');
  for (final b in books.take(3)) {
    print('  - ${b.title} / ${b.author} / ${b.status} / '
        '${b.wordCount}字 / ${b.chapterCount}章 / tags=${b.tags}');
  }
  if (books.isEmpty) {
    print('发现页为空，实测失败');
    exit(1);
  }

  final results = await source.search('仙剑');
  print('搜索“仙剑”：${results.length} 条');
  for (final b in results.take(5)) {
    print('  - ${b.title} / ${b.author} / ${b.status}');
  }
  if (results.isEmpty) {
    print('搜索无结果，实测失败');
    exit(1);
  }

  final detail = await source.getDetail(results.first.id);
  print('详情：${detail.book.title} / ${detail.book.author} / '
      '${detail.book.status}');
  final intro = detail.book.intro;
  print('  简介：${intro.length > 60 ? intro.substring(0, 60) : intro}……');
  print('  章节：${detail.chapters.length} 章，'
      '首章：${detail.chapters.first.title}，'
      '末章：${detail.chapters.last.title}');

  final content = await source.getChapterContent(
    detail.book.id,
    detail.chapters.first.id,
  );
  print('正文长度：${content.length} 字');
  final preview = content.length > 120 ? content.substring(0, 120) : content;
  print('  预览：${preview.replaceAll('\n', ' / ')}');
  if (content.isEmpty || content.contains('付费')) {
    print('正文为空或付费，实测失败');
    exit(1);
  }

  print('实测全部通过');
}
