import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class Log {
  static void error(Object message) {
    if (kDebugMode) {
      print('[ERROR] $message');
    }
  }
}

class UIHelpers {
  static void showError(BuildContext context, Object error) {
    Log.error(error);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error: $error'), backgroundColor: Colors.red),
    );
  }

  static void showSuccess(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  static void showInfo(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  static ButtonStyle get primaryButtonStyle => OutlinedButton.styleFrom(
    minimumSize: const Size(double.infinity, 48),
    foregroundColor: Colors.blue.shade300,
    side: BorderSide(color: Colors.blue.shade400.withValues(alpha: 0.5)),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  );

  static Widget primaryButton({
    required VoidCallback onPressed,
    required Widget child,
  }) {
    return OutlinedButton(
      onPressed: onPressed,
      style: primaryButtonStyle,
      child: child,
    );
  }

  static Widget primaryIconButton({
    required VoidCallback onPressed,
    required IconData icon,
    required String label,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(label),
      style: primaryButtonStyle,
    );
  }
}
