import 'dart:convert';

/// 书源规则：描述一个真实书源的访问方式。
///
/// 规则以 JSON 保存（见 `sources/alicesw.json`），App 启动时先从
/// GitHub raw 地址拉取最新版，失败时用打包进 App 的内置副本。
/// 规则分两部分：
/// - `api`：JSON 接口的 URL 模板（`{page}`、`{keyword}`、`{id}`、
///   `{chapterId}`、`{pageSize}` 为占位符）与结果在 JSON 中的位置；
/// - `fields`：字段映射，写法见 [resolveJsonField]。
class SourceRule {
  const SourceRule({
    required this.id,
    required this.name,
    required this.intro,
    required this.version,
    required this.remoteUrl,
    required this.baseUrls,
    required this.userAgent,
    required this.throttleMs,
    required this.requestTimeoutSeconds,
    required this.apiBasePath,
    required this.discoverUrl,
    required this.discoverListPath,
    required this.searchUrl,
    required this.searchListPath,
    required this.detailUrl,
    required this.detailPath,
    required this.chaptersUrl,
    required this.chaptersListPath,
    required this.chapterUrl,
    required this.chapterContentPath,
    required this.chapterCanReadPath,
    required this.fields,
  });

  final String id;
  final String name;
  final String intro;
  final int version;
  final String remoteUrl;

  /// 候选站源地址（镜像域名），按顺序尝试，第一个成功者生效。
  final List<String> baseUrls;
  final String userAgent;

  /// 两次请求之间的最小间隔（毫秒），避免轰炸目标站。
  final int throttleMs;

  /// 单次请求超时（秒）。
  final int requestTimeoutSeconds;

  final String apiBasePath;
  final String discoverUrl;
  final String discoverListPath;
  final String searchUrl;
  final String searchListPath;
  final String detailUrl;
  final String detailPath;
  final String chaptersUrl;
  final String chaptersListPath;
  final String chapterUrl;
  final String chapterContentPath;
  final String chapterCanReadPath;

  /// 字段映射：键是 App 内部字段名，值是取值表达式。
  final Map<String, String> fields;

  /// 把 URL 模板里的 `{占位符}` 换成给定的值。
  /// 调用方负责对关键词等做 URL 编码。
  String fillUrl(String template, Map<String, String> vars) {
    var out = template;
    vars.forEach((key, value) {
      out = out.replaceAll('{$key}', value);
    });
    return out;
  }

  factory SourceRule.fromJson(Map<String, dynamic> json) {
    String reqStr(String key) {
      final v = json[key];
      if (v is! String || v.isEmpty) {
        throw FormatException('书源规则缺少字段：$key');
      }
      return v;
    }

    final api = json['api'];
    if (api is! Map<String, dynamic>) {
      throw const FormatException('书源规则缺少字段：api');
    }

    String apiStr(String key) {
      final v = api[key];
      if (v is! String || v.isEmpty) {
        throw FormatException('书源规则缺少字段：api.$key');
      }
      return v;
    }

    final rawBases = json['baseUrls'];
    if (rawBases is! List || rawBases.isEmpty) {
      throw const FormatException('书源规则缺少字段：baseUrls');
    }
    final baseUrls = rawBases.map((e) => e.toString()).toList();

    final rawFields = json['fields'];
    if (rawFields is! Map) {
      throw const FormatException('书源规则缺少字段：fields');
    }
    final fields = rawFields.map(
      (k, v) => MapEntry(k.toString(), v.toString()),
    );

    return SourceRule(
      id: reqStr('id'),
      name: reqStr('name'),
      intro: json['intro'] as String? ?? '',
      version: json['version'] is num ? (json['version'] as num).toInt() : 1,
      remoteUrl: reqStr('remoteUrl'),
      baseUrls: baseUrls,
      userAgent: reqStr('userAgent'),
      throttleMs: json['throttleMs'] is num
          ? (json['throttleMs'] as num).toInt()
          : 600,
      requestTimeoutSeconds: json['requestTimeoutSeconds'] is num
          ? (json['requestTimeoutSeconds'] as num).toInt()
          : 15,
      apiBasePath: apiStr('basePath'),
      discoverUrl: apiStr('discover'),
      discoverListPath: apiStr('discoverListPath'),
      searchUrl: apiStr('search'),
      searchListPath: apiStr('searchListPath'),
      detailUrl: apiStr('detail'),
      detailPath: apiStr('detailPath'),
      chaptersUrl: apiStr('chapters'),
      chaptersListPath: apiStr('chaptersListPath'),
      chapterUrl: apiStr('chapter'),
      chapterContentPath: apiStr('chapterContentPath'),
      chapterCanReadPath: apiStr('chapterCanReadPath'),
      fields: fields,
    );
  }

  factory SourceRule.fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('书源规则不是 JSON 对象');
    }
    return SourceRule.fromJson(decoded);
  }
}

/// JSON 字段取值：支持三种写法（可组合）：
/// - `a.b.c`：按点号逐层取；
/// - `tags[].name`：对数组每个元素取 `name`，返回字符串列表；
/// - `a|b|c`：按顺序取第一个非空值（用于不同接口字段名不一致的情况）。
///
/// 找不到、取到空字符串、空列表、空对象时返回 null。
Object? resolveJsonField(Object? json, String spec) {
  for (final alt in spec.split('|')) {
    final value = _resolvePath(json, alt.trim());
    if (!_isEmptyValue(value)) return value;
  }
  return null;
}

bool _isEmptyValue(Object? value) {
  return value == null ||
      (value is String && value.isEmpty) ||
      (value is List && value.isEmpty) ||
      (value is Map && value.isEmpty);
}

Object? _resolvePath(Object? current, String path) {
  if (path.isEmpty) return current;
  var cur = current;
  for (final segment in path.split('.')) {
    if (cur == null) return null;
    if (segment.endsWith('[]')) {
      final key = segment.substring(0, segment.length - 2);
      if (cur is Map<String, dynamic>) {
        final list = cur[key];
        if (list is! List) return null;
        cur = list;
      } else if (cur is List) {
        // 已经是数组时 `[]` 只是投影标记，不做任何事。
      } else {
        return null;
      }
      continue;
    }
    if (cur is Map<String, dynamic>) {
      cur = cur[segment];
    } else if (cur is List) {
      // 对数组每个元素取同一字段，收集非空结果。
      final out = <Object?>[];
      for (final element in cur) {
        final v = _resolvePath(element, segment);
        if (v != null) out.add(v);
      }
      cur = out;
    } else {
      return null;
    }
  }
  return cur;
}
