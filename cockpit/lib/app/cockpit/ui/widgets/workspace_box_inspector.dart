import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import '../../../core/domain/result.dart';
import '../../../core/ui/themes/themes.dart';
import '../../../../i18n/strings.g.dart';

class WorkspaceBoxInspector extends StatefulWidget {
  const WorkspaceBoxInspector({
    super.key,
    required this.title,
    required this.name,
    required this.role,
    required this.onSave,
    required this.onClose,
  });
  final String title, name, role;
  final Future<Result<String, String>> Function(String name, String role)
  onSave;
  final VoidCallback onClose;

  @override
  State<WorkspaceBoxInspector> createState() => _WorkspaceBoxInspectorState();
}

class _WorkspaceBoxInspectorState extends State<WorkspaceBoxInspector> {
  late final _name = TextEditingController(text: widget.name);
  late final _role = TextEditingController(text: widget.role);
  bool _saving = false;
  String? _message;

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final result = await widget.onSave(_name.text, _role.text);
      if (!mounted) return;
      switch (result) {
        case Success():
          widget.onClose();
        case Failure(:final error):
          setState(() => _message = error);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t.workspaceView;
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(
        text,
        style: context.typo.label.copyWith(color: context.colors.text3),
      ),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
      },
      child: ColoredBox(
        color: context.colors.bg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 10, 6),
              child: Row(
                children: [
                  const Icon(Icons.terminal, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.typo.title,
                    ),
                  ),
                  IconButton.ghost(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: widget.onClose,
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    label(t.name),
                    TextField(
                      controller: _name,
                      enabled: !_saving,
                      placeholder: Text(widget.title),
                    ),
                    label(t.optionalRole),
                    TextField(
                      controller: _role,
                      enabled: !_saving,
                      maxLines: 5,
                    ),
                    if (_message != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          _message!,
                          style: context.typo.label.copyWith(
                            color: context.colors.warn,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlineButton(
                      onPressed: widget.onClose,
                      child: Text(t.cancel),
                    ),
                    PrimaryButton(
                      onPressed: _saving ? null : _save,
                      child: Text(t.save),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
