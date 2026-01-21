import 'package:flutter/material.dart';

Future<int?> showCountDialog(BuildContext context) {
  return showDialog<int>(
    context: context,
    builder: (context) => _CountDialog(),
  );
}

class _CountDialog extends StatefulWidget {
  @override
  State<_CountDialog> createState() => _CountDialogState();
}

class _CountDialogState extends State<_CountDialog> {
  final _controller = TextEditingController(text: '10');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create Random Contacts'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Create randomly generated contacts for testing.',
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Number of contacts',
              hintText: 'Enter a number',
              border: OutlineInputBorder(),
            ),
            autocorrect: false,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: Colors.grey.shade300),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () =>
              Navigator.pop(context, int.tryParse(_controller.text)),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue.shade700,
            foregroundColor: Colors.white,
          ),
          child: const Text('Create'),
        ),
      ],
    );
  }
}
