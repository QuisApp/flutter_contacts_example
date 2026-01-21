import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/properties/website.dart';
import 'package:flutter_contacts/models/labels/label.dart';
import 'package:flutter_contacts/models/labels/website_label.dart';

Future<Website?> showWebsiteDialog(
  BuildContext context, {
  Website? website,
}) async {
  final urlController = TextEditingController(text: website?.url ?? '');
  WebsiteLabel initialLabel = website?.label.label ?? WebsiteLabel.homepage;
  // Ensure initial label is supported, fallback to homepage if not
  WebsiteLabel selectedLabel = initialLabel.isSupported
      ? initialLabel
      : WebsiteLabel.values.firstWhere(
          (l) => l.isSupported,
          orElse: () => WebsiteLabel.homepage,
        );
  String? customLabel = website?.label.customLabel;
  final customLabelController = TextEditingController(text: customLabel ?? '');
  bool isCustom = selectedLabel == WebsiteLabel.custom;

  return showDialog<Website>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(website == null ? 'Add Website' : 'Edit Website'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: urlController,
                decoration: const InputDecoration(
                  labelText: 'Website URL',
                  hintText: 'https://example.com',
                ),
                keyboardType: TextInputType.url,
                autocorrect: false,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<WebsiteLabel>(
                initialValue: selectedLabel,
                decoration: const InputDecoration(labelText: 'Label'),
                items: WebsiteLabel.values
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
                      isCustom = value == WebsiteLabel.custom;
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
            onPressed: urlController.text.isNotEmpty
                ? () {
                    final label =
                        isCustom && customLabelController.text.isNotEmpty
                        ? Label(WebsiteLabel.custom, customLabelController.text)
                        : Label(selectedLabel);
                    Navigator.pop(
                      context,
                      Website(
                        url: urlController.text,
                        label: label,
                        metadata: website?.metadata,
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
