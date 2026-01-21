import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/properties/social_media.dart';
import 'package:flutter_contacts/models/labels/label.dart';
import 'package:flutter_contacts/models/labels/social_media_label.dart';

Future<SocialMedia?> showSocialMediaDialog(
  BuildContext context, {
  SocialMedia? socialMedia,
}) async {
  final usernameController = TextEditingController(
    text: socialMedia?.username ?? '',
  );
  SocialMediaLabel initialLabel =
      socialMedia?.label.label ?? SocialMediaLabel.other;
  // Ensure initial label is supported, fallback to other if not
  SocialMediaLabel selectedLabel = initialLabel.isSupported
      ? initialLabel
      : SocialMediaLabel.values.firstWhere(
          (l) => l.isSupported,
          orElse: () => SocialMediaLabel.other,
        );
  String? customLabel = socialMedia?.label.customLabel;
  final customLabelController = TextEditingController(text: customLabel ?? '');
  bool isCustom = selectedLabel == SocialMediaLabel.custom;

  return showDialog<SocialMedia>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(
          socialMedia == null ? 'Add Social Media' : 'Edit Social Media',
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: usernameController,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  hintText: '@username',
                ),
                autocorrect: false,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<SocialMediaLabel>(
                initialValue: selectedLabel,
                decoration: const InputDecoration(labelText: 'Label'),
                items: SocialMediaLabel.values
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
                      isCustom = value == SocialMediaLabel.custom;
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
            onPressed: usernameController.text.isNotEmpty
                ? () {
                    final label =
                        isCustom && customLabelController.text.isNotEmpty
                        ? Label(
                            SocialMediaLabel.custom,
                            customLabelController.text,
                          )
                        : Label(selectedLabel);
                    Navigator.pop(
                      context,
                      SocialMedia(
                        username: usernameController.text,
                        label: label,
                        metadata: socialMedia?.metadata,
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
