import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/properties/relation.dart';
import 'package:flutter_contacts/models/labels/label.dart';
import 'package:flutter_contacts/models/labels/relation_label.dart';

Future<Relation?> showRelationDialog(
  BuildContext context, {
  Relation? relation,
}) async {
  final nameController = TextEditingController(text: relation?.name ?? '');
  RelationLabel initialLabel = relation?.label.label ?? RelationLabel.other;
  // Ensure initial label is supported, fallback to other if not
  RelationLabel selectedLabel = initialLabel.isSupported
      ? initialLabel
      : RelationLabel.values.firstWhere(
          (l) => l.isSupported,
          orElse: () => RelationLabel.other,
        );
  String? customLabel = relation?.label.customLabel;
  final customLabelController = TextEditingController(text: customLabel ?? '');
  bool isCustom = selectedLabel == RelationLabel.custom;

  return showDialog<Relation>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(relation == null ? 'Add Relation' : 'Edit Relation'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  hintText: 'Jane Smith',
                ),
                textCapitalization: TextCapitalization.words,
                autocorrect: false,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<RelationLabel>(
                initialValue: selectedLabel,
                decoration: const InputDecoration(labelText: 'Label'),
                items: RelationLabel.values
                    .where((label) => label.isSupported)
                    .map((label) {
                      return DropdownMenuItem(
                        value: label,
                        child: Text(label.name),
                      );
                    })
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      selectedLabel = value;
                      isCustom = value == RelationLabel.custom;
                    });
                  }
                },
              ),
              if (isCustom) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: customLabelController,
                  decoration: const InputDecoration(
                    labelText: 'Custom Label',
                    hintText: 'Enter custom label',
                  ),
                  textCapitalization: TextCapitalization.words,
                  autocorrect: false,
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: nameController.text.isNotEmpty
                ? () {
                    final label =
                        isCustom && customLabelController.text.isNotEmpty
                        ? Label(
                            RelationLabel.custom,
                            customLabelController.text,
                          )
                        : Label(selectedLabel);
                    Navigator.pop(
                      context,
                      Relation(
                        name: nameController.text,
                        label: label,
                        metadata: relation?.metadata,
                      ),
                    );
                  }
                : null,
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}
