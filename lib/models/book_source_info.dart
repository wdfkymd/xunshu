/// 书源信息：管理页展示与持久化用。
///
/// 注意：这只是书源的登记信息（名称、简介、站源地址、是否启用）。
/// 自定义书源目前不带解析规则，只做登记与启用管理；
/// 真正按规则解析正文的能力以后再接。
class BookSourceInfo {
  const BookSourceInfo({
    required this.id,
    required this.name,
    required this.intro,
    this.baseUrl,
    required this.isBuiltIn,
    this.enabled = true,
  });

  /// 唯一标识：内置源固定为 'alicesw'，自定义源为 'custom-<时间戳>'。
  final String id;

  /// 书源名称，如“爱丽丝书屋”。
  final String name;

  /// 简介。
  final String intro;

  /// 站源地址（base URL），内置书源一般为空。
  final String? baseUrl;

  /// 是否内置：内置书源可以禁用，但不能编辑或删除。
  final bool isBuiltIn;

  /// 是否启用：禁用的书源在发现与搜索里不再出现。
  final bool enabled;

  BookSourceInfo copyWith({
    String? name,
    String? intro,
    String? baseUrl,
    bool? enabled,
  }) {
    return BookSourceInfo(
      id: id,
      name: name ?? this.name,
      intro: intro ?? this.intro,
      baseUrl: baseUrl ?? this.baseUrl,
      isBuiltIn: isBuiltIn,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'intro': intro,
        'baseUrl': baseUrl,
        'isBuiltIn': isBuiltIn,
        'enabled': enabled,
      };

  factory BookSourceInfo.fromJson(Map<String, dynamic> json) =>
      BookSourceInfo(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        intro: json['intro'] as String? ?? '',
        baseUrl: json['baseUrl'] as String?,
        isBuiltIn: json['isBuiltIn'] as bool? ?? false,
        enabled: json['enabled'] as bool? ?? true,
      );
}
