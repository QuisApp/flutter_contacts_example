import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/properties/email.dart';
import 'package:flutter_contacts/models/labels/label.dart';
import 'package:flutter_contacts/models/labels/email_label.dart';

Future<Email?> showEmailDialog(BuildContext context, {Email? email}) async {
  final addressController = TextEditingController(text: email?.address ?? '');
  EmailLabel initialLabel = email?.label.label ?? EmailLabel.home;
  // Ensure initial label is supported, fallback to home if not
  EmailLabel selectedLabel = initialLabel.isSupported
      ? initialLabel
      : EmailLabel.values.firstWhere(
          (l) => l.isSupported,
          orElse: () => EmailLabel.home,
        );
  String? customLabel = email?.label.customLabel;
  final customLabelController = TextEditingController(text: customLabel ?? '');
  bool isCustom = selectedLabel == EmailLabel.custom;

  return showDialog<Email>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(email == null ? 'Add Email' : 'Edit Email'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: addressController,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  hintText: 'john.doe@example.com',
                ),
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<EmailLabel>(
                initialValue: selectedLabel,
                decoration: const InputDecoration(labelText: 'Label'),
                items: EmailLabel.values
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
                      isCustom = value == EmailLabel.custom;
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
            onPressed: addressController.text.isNotEmpty
                ? () {
                    final label =
                        isCustom && customLabelController.text.isNotEmpty
                        ? Label(EmailLabel.custom, customLabelController.text)
                        : Label(selectedLabel);
                    Navigator.pop(
                      context,
                      Email(
                        address: addressController.text,
                        label: label,
                        metadata: email?.metadata,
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
