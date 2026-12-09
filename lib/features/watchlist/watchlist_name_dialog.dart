import 'package:flutter/material.dart';

import '../../core/config.dart';

/// Asks for a watchlist name. Returns the trimmed name, or null if cancelled.
Future<String?> showWatchlistNameDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required String? Function(String name) validator,
  String initialValue = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _WatchlistNameDialog(
      title: title,
      confirmLabel: confirmLabel,
      validator: validator,
      initialValue: initialValue,
    ),
  );
}

class _WatchlistNameDialog extends StatefulWidget {
  const _WatchlistNameDialog({
    required this.title,
    required this.confirmLabel,
    required this.validator,
    required this.initialValue,
  });

  final String title;
  final String confirmLabel;
  final String? Function(String name) validator;
  final String initialValue;

  @override
  State<_WatchlistNameDialog> createState() => _WatchlistNameDialogState();
}

class _WatchlistNameDialogState extends State<_WatchlistNameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue);
  String? _error;

  void _submit() {
    final error = widget.validator(_controller.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: AppConfig.maxWatchlistNameLength,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(labelText: 'Name', errorText: _error),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
