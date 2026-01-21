import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/properties/address.dart';
import 'package:flutter_contacts/models/labels/label.dart';
import 'package:flutter_contacts/models/labels/address_label.dart';

Future<Address?> showAddressDialog(
  BuildContext context, {
  Address? address,
}) async {
  final streetController = TextEditingController(text: address?.street ?? '');
  final cityController = TextEditingController(text: address?.city ?? '');
  final stateController = TextEditingController(text: address?.state ?? '');
  final postalCodeController = TextEditingController(
    text: address?.postalCode ?? '',
  );
  final countryController = TextEditingController(text: address?.country ?? '');

  // Android-only fields
  final poBoxController = TextEditingController(text: address?.poBox ?? '');
  final neighborhoodController = TextEditingController(
    text: address?.neighborhood ?? '',
  );

  // iOS-only fields
  final isoCountryCodeController = TextEditingController(
    text: address?.isoCountryCode ?? '',
  );
  final subAdministrativeAreaController = TextEditingController(
    text: address?.subAdministrativeArea ?? '',
  );
  final subLocalityController = TextEditingController(
    text: address?.subLocality ?? '',
  );

  AddressLabel initialLabel = address?.label.label ?? AddressLabel.home;
  // Ensure initial label is supported, fallback to home if not
  AddressLabel selectedLabel = initialLabel.isSupported
      ? initialLabel
      : AddressLabel.values.firstWhere(
          (l) => l.isSupported,
          orElse: () => AddressLabel.home,
        );
  String? customLabel = address?.label.customLabel;
  final customLabelController = TextEditingController(text: customLabel ?? '');
  bool isCustom = selectedLabel == AddressLabel.custom;

  // Check if any platform-specific fields have values to determine initial expanded state
  bool hasPlatformFields =
      (Platform.isAndroid &&
          (address?.poBox != null || address?.neighborhood != null)) ||
      ((Platform.isIOS || Platform.isMacOS) &&
          (address?.isoCountryCode != null ||
              address?.subAdministrativeArea != null ||
              address?.subLocality != null));
  bool showMoreFields = hasPlatformFields;

  return showDialog<Address>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        // Check if at least one basic field (excluding advanced) is non-empty after trimming
        bool isSaveEnabled() {
          return streetController.text.trim().isNotEmpty ||
              cityController.text.trim().isNotEmpty ||
              stateController.text.trim().isNotEmpty ||
              postalCodeController.text.trim().isNotEmpty ||
              countryController.text.trim().isNotEmpty;
        }

        return AlertDialog(
          title: Text(address == null ? 'Add Address' : 'Edit Address'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: streetController,
                  decoration: const InputDecoration(labelText: 'Street'),
                  textCapitalization: TextCapitalization.words,
                  autocorrect: false,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: cityController,
                  decoration: const InputDecoration(labelText: 'City'),
                  textCapitalization: TextCapitalization.words,
                  autocorrect: false,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: stateController,
                  decoration: const InputDecoration(labelText: 'State'),
                  textCapitalization: TextCapitalization.words,
                  autocorrect: false,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: postalCodeController,
                  decoration: const InputDecoration(labelText: 'Postal Code'),
                  autocorrect: false,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: countryController,
                  decoration: const InputDecoration(labelText: 'Country'),
                  textCapitalization: TextCapitalization.words,
                  autocorrect: false,
                  onChanged: (_) => setState(() {}),
                ),
                // More fields toggle
                if (Platform.isAndroid ||
                    Platform.isIOS ||
                    Platform.isMacOS) ...[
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
                // Platform-specific fields (hidden behind "more fields")
                if (showMoreFields) ...[
                  // Android-only fields
                  if (Platform.isAndroid) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: poBoxController,
                      decoration: const InputDecoration(
                        labelText: 'P.O. Box',
                        hintText: 'e.g., PO Box 123',
                      ),
                      autocorrect: false,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: neighborhoodController,
                      decoration: const InputDecoration(
                        labelText: 'Neighborhood',
                        hintText: 'e.g., Greenwich Village',
                      ),
                      textCapitalization: TextCapitalization.words,
                      autocorrect: false,
                    ),
                  ],
                  // iOS-only fields
                  if (Platform.isIOS || Platform.isMacOS) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: isoCountryCodeController,
                      decoration: const InputDecoration(
                        labelText: 'ISO Country Code',
                        hintText: 'e.g., US, GB, FR',
                      ),
                      autocorrect: false,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: subAdministrativeAreaController,
                      decoration: const InputDecoration(
                        labelText: 'Sub-Administrative Area',
                        hintText: 'e.g., County',
                      ),
                      textCapitalization: TextCapitalization.words,
                      autocorrect: false,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: subLocalityController,
                      decoration: const InputDecoration(
                        labelText: 'Sub-Locality',
                        hintText: 'e.g., Neighborhood or District',
                      ),
                      textCapitalization: TextCapitalization.words,
                      autocorrect: false,
                    ),
                  ],
                ],
                const SizedBox(height: 16),
                DropdownButtonFormField<AddressLabel>(
                  initialValue: selectedLabel,
                  decoration: const InputDecoration(labelText: 'Label'),
                  items: AddressLabel.values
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
                        isCustom = value == AddressLabel.custom;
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
              onPressed: isSaveEnabled()
                  ? () {
                      final label =
                          isCustom && customLabelController.text.isNotEmpty
                          ? Label(
                              AddressLabel.custom,
                              customLabelController.text,
                            )
                          : Label(selectedLabel);
                      Navigator.pop(
                        context,
                        Address(
                          street: streetController.text.trim().isNotEmpty
                              ? streetController.text.trim()
                              : null,
                          city: cityController.text.trim().isNotEmpty
                              ? cityController.text.trim()
                              : null,
                          state: stateController.text.trim().isNotEmpty
                              ? stateController.text.trim()
                              : null,
                          postalCode:
                              postalCodeController.text.trim().isNotEmpty
                              ? postalCodeController.text.trim()
                              : null,
                          country: countryController.text.trim().isNotEmpty
                              ? countryController.text.trim()
                              : null,
                          // Android-only fields
                          poBox:
                              Platform.isAndroid &&
                                  poBoxController.text.trim().isNotEmpty
                              ? poBoxController.text.trim()
                              : null,
                          neighborhood:
                              Platform.isAndroid &&
                                  neighborhoodController.text.trim().isNotEmpty
                              ? neighborhoodController.text.trim()
                              : null,
                          // iOS-only fields
                          isoCountryCode:
                              (Platform.isIOS || Platform.isMacOS) &&
                                  isoCountryCodeController.text
                                      .trim()
                                      .isNotEmpty
                              ? isoCountryCodeController.text.trim()
                              : null,
                          subAdministrativeArea:
                              (Platform.isIOS || Platform.isMacOS) &&
                                  subAdministrativeAreaController.text
                                      .trim()
                                      .isNotEmpty
                              ? subAdministrativeAreaController.text.trim()
                              : null,
                          subLocality:
                              (Platform.isIOS || Platform.isMacOS) &&
                                  subLocalityController.text.trim().isNotEmpty
                              ? subLocalityController.text.trim()
                              : null,
                          label: label,
                          metadata: address?.metadata,
                        ),
                      );
                    }
                  : null,
              child: const Text('Save'),
            ),
          ],
        );
      },
    ),
  );
}
