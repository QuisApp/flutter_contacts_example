import 'package:flutter/material.dart';

class EditableListField<T> extends StatelessWidget {
  final List<T> items;
  final String Function(T)? labelBuilder;
  final String Function(T)? valueBuilder;
  final Future<void> Function() onAdd;
  final Future<void> Function(int) onEdit;
  final void Function(int) onDelete;

  const EditableListField({
    super.key,
    required this.items,
    this.labelBuilder,
    this.valueBuilder,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ...items.asMap().entries.map(
        (e) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text(valueBuilder?.call(e.value) ?? ''),
            subtitle: labelBuilder != null
                ? Text(
                    labelBuilder!(e.value),
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  )
                : null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(Icons.edit, size: 20, color: Colors.grey.shade600),
                  onPressed: () => onEdit(e.key),
                  tooltip: 'Edit',
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: Colors.grey.shade600,
                  ),
                  onPressed: () => onDelete(e.key),
                  tooltip: 'Delete',
                  style: IconButton.styleFrom(
                    foregroundColor: Colors.red.shade400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      OutlinedButton.icon(
        onPressed: onAdd,
        icon: const Icon(Icons.add, size: 20),
        label: const Text('Add'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 48),
          foregroundColor: Colors.blue.shade300,
          side: BorderSide(color: Colors.blue.shade400.withValues(alpha: 0.5)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    ],
  );
}
