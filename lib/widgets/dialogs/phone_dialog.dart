import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/properties/phone.dart';
import 'package:flutter_contacts/models/labels/label.dart';
import 'package:flutter_contacts/models/labels/phone_label.dart';
import 'package:phone_number_controller/phone_number_controller.dart';

Future<Phone?> showPhoneDialog(BuildContext context, {Phone? phone}) async {
  PhoneLabel initialLabel = phone?.label.label ?? PhoneLabel.mobile;
  // Ensure initial label is supported, fallback to mobile if not
  PhoneLabel selectedLabel = initialLabel.isSupported
      ? initialLabel
      : PhoneLabel.values.firstWhere(
          (l) => l.isSupported,
          orElse: () => PhoneLabel.mobile,
        );

  return showDialog<Phone>(
    context: context,
    builder: (context) =>
        _PhoneDialogContent(phone: phone, selectedLabel: selectedLabel),
  );
}

class _PhoneDialogContent extends StatefulWidget {
  final Phone? phone;
  final PhoneLabel selectedLabel;

  const _PhoneDialogContent({required this.phone, required this.selectedLabel});

  @override
  State<_PhoneDialogContent> createState() => _PhoneDialogContentState();
}

class _PhoneDialogContentState extends State<_PhoneDialogContent> {
  late PhoneNumberController _numberController;
  late TextEditingController _customLabelController;
  late PhoneLabel _selectedLabel;
  late bool _isCustom;
  bool _isSaveEnabled = false;

  @override
  void initState() {
    super.initState();
    _selectedLabel = widget.selectedLabel;
    _isCustom = widget.selectedLabel == PhoneLabel.custom;
    // Initialize PhoneNumberController
    _numberController = PhoneNumberController(countryCode: 'us');
    // Set initial value if editing existing phone
    if (widget.phone?.number != null && widget.phone!.number.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _numberController.text = widget.phone!.number;
        _updateSaveEnabled();
      });
    }
    // Initialize custom label controller
    _customLabelController = TextEditingController(
      text: widget.phone?.label.customLabel ?? '',
    );
    // Add listeners to update save button state
    _numberController.addListener(_updateSaveEnabled);
    _customLabelController.addListener(_updateSaveEnabled);
    // Set initial enabled state
    _updateSaveEnabled();
  }

  void _updateSaveEnabled() {
    final isEnabled = _numberController.text.isNotEmpty;
    if (_isSaveEnabled != isEnabled) {
      setState(() {
        _isSaveEnabled = isEnabled;
      });
    }
  }

  @override
  void dispose() {
    _numberController.removeListener(_updateSaveEnabled);
    _customLabelController.removeListener(_updateSaveEnabled);
    _numberController.dispose();
    _customLabelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.phone == null ? 'Add Phone' : 'Edit Phone'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _numberController,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                hintText: '+1-555-123-4567',
              ),
              keyboardType: TextInputType.phone,
              autocorrect: false,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<PhoneLabel>(
              initialValue: _selectedLabel,
              decoration: const InputDecoration(labelText: 'Label'),
              items: PhoneLabel.values.where((label) => label.isSupported).map((
                label,
              ) {
                return DropdownMenuItem(value: label, child: Text(label.name));
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedLabel = value;
                    _isCustom = value == PhoneLabel.custom;
                  });
                }
              },
            ),
            if (_isCustom) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _customLabelController,
                decoration: const InputDecoration(
                  labelText: 'Custom Label',
                  hintText: 'Enter custom label',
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
          onPressed: _isSaveEnabled
              ? () {
                  final label =
                      _isCustom && _customLabelController.text.isNotEmpty
                      ? Label(PhoneLabel.custom, _customLabelController.text)
                      : Label(_selectedLabel);
                  Navigator.pop(
                    context,
                    Phone(
                      number: _numberController.text,
                      label: label,
                      metadata: widget.phone?.metadata,
                    ),
                  );
                }
              : null,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
