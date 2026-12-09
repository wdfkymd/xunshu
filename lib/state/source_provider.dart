import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/book_source_info.dart';
import '../services/book_source.dart';
import '../services/demo_source.dart';

/// 书源管理状态：书源列表 + 启用状态，持久化到本地。
///
/// - 内置演示书源固定存在，可以禁用，但不能编辑或删除；
/// - 自定义书源由用户在书源管理页添加，可编辑、可删除；
/// - 自定义书源目前只有登记信息、还没有解析规则，所以不参与取数；
///   发现与搜索只汇总已启用且有解析实现的书源（目前只有演示书源）。
class SourceProvider extends ChangeNotifier {
  static const String _storageKey = 'xunshu.sources.v1';

  /// 内置演示书源的 id。
  static const String demoId = 'demo';

  bool _loaded = false;
  bool _demoEnabled = true;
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

  /// 全部书源：内置演示书源 + 用户添加的自定义书源。
  List<BookSourceInfo> get sources => [demoSource, ..._customSources];

  List<BookSourceInfo> get customSources =>
      List.unmodifiable(_customSources);

  int get totalCount => sources.length;

  int get enabledCount => sources.where((s) => s.enabled).length;

  /// 当前启用的、真正能提供数据的书源实现。
  List<BookSource> get activeSources {
    if (!_demoEnabled) return const [];
    return [DemoBookSource.instance];
  }

  /// 启用状态签名：发现页靠它感知书源变化并重新加载。
  String get activeSignature {
    final ids = <String>[
      if (_demoEnabled) demoId,
      ..._customSources.where((s) => s.enabled).map((s) => s.id),
    ];
    return ids.join(',');
  }

  /// 从本地存储加载：演示书源的启用状态 + 自定义书源列表。
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _demoEnabled = data['demoEnabled'] as bool? ?? true;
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
      // 存储损坏或不可用时回到默认（仅演示书源、已启用），不崩溃。
      _demoEnabled = true;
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
    if (id == demoId) return;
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
        'custom': _customSources.map((s) => s.toJson()).toList(),
      }),
    );
  }
}
