import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'source_rule.dart';

/// 爱丽丝书屋规则的远程地址（与 `sources/alicesw.json` 是同一份文件）。
const String _remoteRuleUrl =
    'https://raw.githubusercontent.com/wdfkymd/xunshu/main/sources/alicesw.json';

/// 打包进 App 的内置规则副本，与远程文件同名同内容。
const String _bundledRuleAsset = 'sources/alicesw.json';

/// 加载爱丽丝书屋的规则：先拉 GitHub raw 上的最新版，
/// 网络失败或内容无效时用内置副本；两者都失败返回 null。
Future<SourceRule?> loadAliceRule() async {
  try {
    final resp = await http
        .get(
          Uri.parse(_remoteRuleUrl),
          headers: {'User-Agent': 'xunshu/1.0'},
        )
        .timeout(const Duration(seconds: 10));
    if (resp.statusCode == 200) {
      final rule =
          SourceRule.fromJsonString(utf8.decode(resp.bodyBytes));
      if (rule.id == 'alicesw') return rule;
    }
  } catch (_) {
    // 网络失败时用内置副本。
  }
  try {
    final raw = await rootBundle.loadString(_bundledRuleAsset);
    final rule = SourceRule.fromJsonString(raw);
    if (rule.id == 'alicesw') return rule;
    return null;
  } catch (_) {
    return null;
  }
}
