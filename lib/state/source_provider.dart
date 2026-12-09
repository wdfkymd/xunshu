import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/book_source_info.dart';
import '../services/alicesw_loader.dart';
import '../services/book_source.dart';
import '../services/demo_source.dart';
import '../services/rule_book_source.dart';

/// 书源管理状态：书源列表 + 启用状态，持久化到本地。
///
/// - 内置书源有两个：演示书源（本地示例书）和爱丽丝书屋（规则驱动的
///   真实书源，规则见 `sources/alicesw.json`）；内置书源可以禁用，
///   但不能编辑或删除；
/// - 自定义书源由用户在书源管理页添加，可编辑、可删除；自定义书源
///   目前只有登记信息、还没有解析规则，所以不参与取数。
class SourceProvider extends ChangeNotifier {
  static const String _storageKey = 'xunshu.sources.v1';

  /// 内置演示书源的 id。
  static const String demoId = 'demo';

  /// 内置爱丽丝书屋源的 id。
  static const String aliceId = 'alicesw';

  /// 爱丽丝书屋的规则驱动实现：构造时即在后台加载规则
  /// （先拉 GitHub raw，失败用内置副本），各方法第一次调用时等待它。
  final RuleBookSource aliceBookSource = RuleBookSource(
    ruleLoader: loadAliceRule,
  );

  bool _loaded = false;
  bool _demoEnabled = true;
  bool _aliceEnabled = true;
  final List<BookSourceInfo> _customSources = [];

  /// 是否已从本地存储加载完成。
  bool get loaded => _loaded;

  /// 内置演示书源（带当前启用状态）。
  BookSourceInfo get demoSource => BookSourceInfo(
        id: demoId,
        name: '演示书源',
        intro: '内置演示书源：6 本示例书，仅用于验证界面流程',
        isBuiltIn: true,
        enabled: _demoEnabled,
      );

  /// 内置爱丽丝书屋源（带当前启用状态）。
  /// 站内作品多带 R18 标识（含成人内容），简介里如实标注。
  BookSourceInfo get aliceSource => BookSourceInfo(
        id: aliceId,
        name: '爱丽丝书屋',
        intro: '爱丽丝书屋（ALICESW.COM）：免费小说创作网站；站内作品多带 R18 标识（含成人内容）',
        baseUrl: 'https://alicesw2.homes',
        isBuiltIn: true,
        enabled: _aliceEnabled,
      );

  /// 全部书源：内置书源 + 用户添加的自定义书源。
  List<BookSourceInfo> get sources => [
        demoSource,
        aliceSource,
        ..._customSources,
      ];

  List<BookSourceInfo> get customSources =>
      List.unmodifiable(_customSources);

  int get totalCount => sources.length;

  int get enabledCount => sources.where((s) => s.enabled).length;

  /// 当前启用的、真正能提供数据的书源实现。
  /// 爱丽丝书屋在前，真实书先出现；演示书源在后。
  List<BookSource> get activeSources {
    final list = <BookSource>[];
    if (_aliceEnabled) list.add(aliceBookSource);
    if (_demoEnabled) list.add(DemoBookSource.instance);
    return list;
  }

  /// 按书 id 判断它属于哪个书源（详情页、阅读器用）。
  /// 爱丽丝书屋的书 id 形如 `alicesw:647257`，其余归演示书源。
  BookSource sourceForBook(String bookId) {
    if (bookId.startsWith(RuleBookSource.aliceIdPrefix)) {
      return aliceBookSource;
    }
    return DemoBookSource.instance;
  }

  /// 启用状态签名：发现页靠它感知书源变化并重新加载。
  String get activeSignature {
    final ids = <String>[
      if (_aliceEnabled) aliceId,
      if (_demoEnabled) demoId,
      ..._customSources.where((s) => s.enabled).map((s) => s.id),
    ];
    return ids.join(',');
  }

  /// 从本地存储加载：内置书源的启用状态 + 自定义书源列表。
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _demoEnabled = data['demoEnabled'] as bool? ?? true;
        _aliceEnabled = data['aliceEnabled'] as bool? ?? true;
        final custom = data['custom'] as List?;
        _customSources
          ..clear()
          ..addAll(
            (custom ?? []).map(
              (e) => BookSourceInfo.fromJson(e as Map<String, dynamic>),
            ),
          );
      }
    } catch (_) {
      // 存储损坏或不可用时回到默认（内置书源全部启用），不崩溃。
      _demoEnabled = true;
      _aliceEnabled = true;
      _customSources.clear();
    }
    _loaded = true;
    notifyListeners();
  }

  /// 添加自定义书源（默认启用）。
  Future<void> addSource({
    required String name,
    required String intro,
    required String baseUrl,
  }) async {
    final info = BookSourceInfo(
      id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      intro: intro,
      baseUrl: baseUrl,
      isBuiltIn: false,
      enabled: true,
    );
    _customSources.add(info);
    notifyListeners();
    await _save();
  }

  /// 编辑自定义书源（内置书源不允许编辑）。
  Future<void> updateSource(
    String id, {
    required String name,
    required String intro,
    required String baseUrl,
  }) async {
    final index = _customSources.indexWhere((s) => s.id == id);
    if (index < 0) return;
    _customSources[index] = _customSources[index].copyWith(
      name: name,
      intro: intro,
      baseUrl: baseUrl,
    );
    notifyListeners();
    await _save();
  }

  /// 删除自定义书源（内置书源不允许删除）。
  Future<void> removeSource(String id) async {
    if (id == demoId || id == aliceId) return;
    final before = _customSources.length;
    _customSources.removeWhere((s) => s.id == id);
    if (_customSources.length == before) return;
    notifyListeners();
    await _save();
  }

  /// 启用 / 禁用某个书源。
  Future<void> setEnabled(String id, bool enabled) async {
    if (id == demoId) {
      if (_demoEnabled == enabled) return;
      _demoEnabled = enabled;
    } else if (id == aliceId) {
      if (_aliceEnabled == enabled) return;
      _aliceEnabled = enabled;
    } else {
      final index = _customSources.indexWhere((s) => s.id == id);
      if (index < 0 || _customSources[index].enabled == enabled) return;
      _customSources[index] =
          _customSources[index].copyWith(enabled: enabled);
    }
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'demoEnabled': _demoEnabled,
        'aliceEnabled': _aliceEnabled,
        'custom': _customSources.map((s) => s.toJson()).toList(),
      }),
    );
  }
}
