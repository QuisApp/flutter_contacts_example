import 'package:flutter/material.dart';

/// Shows a blocking modal dialog that cannot be dismissed.
/// Used for batch operations like creating or deleting multiple contacts.
Future<T?> showOperationProgressDialog<T>({
  required BuildContext context,
  required String message,
  required Future<T> operation,
}) async {
  // Show the dialog immediately
  final navigator = Navigator.of(context);
  showDialog<void>(
    context: context,
    barrierDismissible: false, // Cannot dismiss by tapping outside
    builder: (context) => PopScope(
      canPop: false, // Prevent back button dismissal
      child: Dialog(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                message,
                style: const TextStyle(fontSize: 16),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  try {
    // Wait for the operation to complete
    final result = await operation;
    // Close the dialog
    navigator.pop();
    return result;
  } catch (e) {
    // Close the dialog even if there's an error
    navigator.pop();
    rethrow;
  }
}
