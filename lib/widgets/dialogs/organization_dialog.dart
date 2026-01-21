import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/properties/organization.dart';

Future<Organization?> showOrganizationDialog(
  BuildContext context, {
  Organization? organization,
}) async {
  final nameController = TextEditingController(text: organization?.name ?? '');
  final jobTitleController = TextEditingController(
    text: organization?.jobTitle ?? '',
  );
  final departmentNameController = TextEditingController(
    text: organization?.departmentName ?? '',
  );
  final phoneticNameController = TextEditingController(
    text: organization?.phoneticName ?? '',
  );

  // Android-only fields
  final jobDescriptionController = TextEditingController(
    text: organization?.jobDescription ?? '',
  );
  final symbolController = TextEditingController(
    text: organization?.symbol ?? '',
  );
  final officeLocationController = TextEditingController(
    text: organization?.officeLocation ?? '',
  );

  // Check if any platform-specific fields have values to determine initial expanded state
  bool hasPlatformFields =
      Platform.isAndroid &&
      (organization?.jobDescription != null ||
          organization?.symbol != null ||
          organization?.officeLocation != null);
  bool showMoreFields = hasPlatformFields;

  return showDialog<Organization>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(
          organization == null ? 'Add Organization' : 'Edit Organization',
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Company Name',
                  hintText: 'e.g., Acme Corp',
                ),
                textCapitalization: TextCapitalization.words,
                autocorrect: false,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: jobTitleController,
                decoration: const InputDecoration(
                  labelText: 'Job Title',
                  hintText: 'e.g., Software Engineer',
                ),
                textCapitalization: TextCapitalization.words,
                autocorrect: false,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: departmentNameController,
                decoration: const InputDecoration(
                  labelText: 'Department',
                  hintText: 'e.g., Engineering',
                ),
                textCapitalization: TextCapitalization.words,
                autocorrect: false,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneticNameController,
                decoration: const InputDecoration(
                  labelText: 'Phonetic Organization Name',
                  hintText: 'Pronunciation guide',
                ),
                autocorrect: false,
              ),
              // More fields toggle (Android-only fields)
              if (Platform.isAndroid) ...[
                const SizedBox(height: 12),
                InkWell(
                  onTap: () {
                    setState(() {
                      showMoreFields = !showMoreFields;
                    });
                  },
                  child: Row(
                    children: [
                      Text(
                        'More fields',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        showMoreFields
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        color: Theme.of(context).colorScheme.primary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ],
              // Android-only fields (hidden behind "more fields")
              if (showMoreFields && Platform.isAndroid) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: jobDescriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Job Description',
                    hintText: 'e.g., Develops mobile applications',
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  autocorrect: false,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: symbolController,
                  decoration: const InputDecoration(
                    labelText: 'Symbol',
                    hintText: 'e.g., Stock ticker symbol',
                  ),
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: officeLocationController,
                  decoration: const InputDecoration(
                    labelText: 'Office Location',
                    hintText: 'e.g., Building A, Floor 5',
                  ),
                  textCapitalization: TextCapitalization.words,
                  autocorrect: false,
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
            onPressed: () {
              Navigator.pop(
                context,
                Organization(
                  name: nameController.text.isNotEmpty
                      ? nameController.text
                      : null,
                  jobTitle: jobTitleController.text.isNotEmpty
                      ? jobTitleController.text
                      : null,
                  departmentName: departmentNameController.text.isNotEmpty
                      ? departmentNameController.text
                      : null,
                  phoneticName: phoneticNameController.text.isNotEmpty
                      ? phoneticNameController.text
                      : null,
                  // Android-only fields
                  jobDescription:
                      Platform.isAndroid &&
                          jobDescriptionController.text.isNotEmpty
                      ? jobDescriptionController.text
                      : null,
                  symbol: Platform.isAndroid && symbolController.text.isNotEmpty
                      ? symbolController.text
                      : null,
                  officeLocation:
                      Platform.isAndroid &&
                          officeLocationController.text.isNotEmpty
                      ? officeLocationController.text
                      : null,
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}
