import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book_source_info.dart';
import '../state/source_provider.dart';

/// 书源管理页：查看、启用/禁用、添加、编辑、删除书源。
///
/// - 内置爱丽丝书屋可以禁用，但不能编辑或删除；
/// - 自定义书源可编辑、可删除；
/// - 书源列表与启用状态保存在本地，重启 App 后还在；
/// - 自定义书源目前只做登记与启用管理，解析规则以后再接。
class SourceManagePage extends StatelessWidget {
  const SourceManagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SourceProvider>();
    final sources = provider.sources;
    return Scaffold(
      appBar: AppBar(
        title: const Text('书源管理'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: '添加书源',
            onPressed: () => _showSourceForm(context),
          ),
        ],
      ),
      body: !provider.loaded
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    itemCount: sources.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      return _SourceRow(source: sources[index]);
                    },
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Text(
                    '自定义书源目前只做登记与启用管理，真正的按规则解析正文以后再接。',
                    style: TextStyle(fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
    );
  }

  /// 添加书源表单；填好后保存进列表。
  Future<void> _showSourceForm(
    BuildContext context, {
    BookSourceInfo? existing,
  }) async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => _SourceFormDialog(existing: existing),
    );
    if (result == null || !context.mounted) return;
    final provider = context.read<SourceProvider>();
    if (existing == null) {
      await provider.addSource(
        name: result['name']!,
        intro: result['intro']!,
        baseUrl: result['baseUrl']!,
      );
    } else {
      await provider.updateSource(
        existing.id,
        name: result['name']!,
        intro: result['intro']!,
        baseUrl: result['baseUrl']!,
      );
    }
  }
}

/// 书源列表的一行：图标 + 名称/简介/地址 + 启用开关（+ 自定义源的操作菜单）。
class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.source});

  final BookSourceInfo source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.primaryContainer,
        child: Icon(
          source.isBuiltIn ? Icons.menu_book : Icons.public,
          color: theme.colorScheme.onPrimaryContainer,
        ),
      ),
      title: Text(source.name),
      subtitle: Text(
        source.isBuiltIn
            ? source.intro
            : '${source.intro}\n${source.baseUrl ?? ''}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      isThreeLine: !source.isBuiltIn,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!source.isBuiltIn)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              tooltip: '更多操作',
              onSelected: (value) {
                if (value == 'edit') {
                  _edit(context);
                } else if (value == 'delete') {
                  _confirmDelete(context);
                }
              },
              itemBuilder: (ctx) => const [
                PopupMenuItem(value: 'edit', child: Text('编辑')),
                PopupMenuItem(value: 'delete', child: Text('删除')),
              ],
            ),
          Switch(
            value: source.enabled,
            onChanged: (v) => context.read<SourceProvider>().setEnabled(
                  source.id,
                  v,
                ),
          ),
        ],
      ),
    );
  }

  void _edit(BuildContext context) {
    _openEditDialog(context);
  }

  Future<void> _openEditDialog(BuildContext context) async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => _SourceFormDialog(existing: source),
    );
    if (result == null || !context.mounted) return;
    await context.read<SourceProvider>().updateSource(
          source.id,
          name: result['name']!,
          intro: result['intro']!,
          baseUrl: result['baseUrl']!,
        );
  }

  /// 删除自定义书源前先确认。
  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除书源'),
        content: Text('确定要删除书源“${source.name}”吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<SourceProvider>().removeSource(source.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已删除书源：${source.name}')),
        );
      }
    }
  }
}

/// 添加 / 编辑书源的表单对话框：名称、简介、站源地址。
class _SourceFormDialog extends StatefulWidget {
  const _SourceFormDialog({this.existing});

  /// 编辑时传入现有书源；添加时为空。
  final BookSourceInfo? existing;

  @override
  State<_SourceFormDialog> createState() => _SourceFormDialogState();
}

class _SourceFormDialogState extends State<_SourceFormDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _introController;
  late final TextEditingController _baseUrlController;
  String? _nameError;
  String? _baseUrlError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existing?.name ?? '',
    );
    _introController = TextEditingController(
      text: widget.existing?.intro ?? '',
    );
    _baseUrlController = TextEditingController(
      text: widget.existing?.baseUrl ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _introController.dispose();
    _baseUrlController.dispose();
    super.dispose();
  }

  bool _validate() {
    var ok = true;
    final name = _nameController.text.trim();
    final baseUrl = _baseUrlController.text.trim();
    setState(() {
      _nameError = name.isEmpty ? '请填写书源名称' : null;
      final uri = Uri.tryParse(baseUrl);
      _baseUrlError = baseUrl.isEmpty
          ? '请填写站源地址'
          : (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https'))
              ? '站源地址需以 http:// 或 https:// 开头'
              : null;
      if (_nameError != null || _baseUrlError != null) ok = false;
    });
    return ok;
  }

  void _save() {
    if (!_validate()) return;
    Navigator.pop(context, {
      'name': _nameController.text.trim(),
      'intro': _introController.text.trim(),
      'baseUrl': _baseUrlController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return AlertDialog(
      title: Text(isEdit ? '编辑书源' : '添加书源'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: '名称',
                hintText: '如：示例书城',
                errorText: _nameError,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _introController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: '简介',
                hintText: '一句话介绍这个书源（可选）',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _baseUrlController,
              textInputAction: TextInputAction.done,
              keyboardType: TextInputType.url,
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(
                labelText: '站源地址',
                hintText: '如：https://example.com',
                errorText: _baseUrlError,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(isEdit ? '保存' : '添加'),
        ),
      ],
    );
  }
}
