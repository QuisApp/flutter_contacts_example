import 'package:flutter/material.dart';
import '../../utils/ui_helpers.dart';

class AddButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;

  const AddButton({super.key, required this.onPressed, this.label = 'Add'});

  @override
  Widget build(BuildContext context) {
    return UIHelpers.primaryIconButton(
      onPressed: onPressed,
      icon: Icons.add,
      label: label,
    );
  }
}
