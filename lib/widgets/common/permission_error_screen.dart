import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/permissions/permission_status.dart';
import 'package:app_settings/app_settings.dart';

class PermissionErrorScreen extends StatelessWidget {
  final PermissionStatus permissionStatus;
  final VoidCallback? onRetry;

  const PermissionErrorScreen({
    super.key,
    required this.permissionStatus,
    this.onRetry,
  });

  String get _title {
    switch (permissionStatus) {
      case PermissionStatus.permanentlyDenied:
        return 'Contacts Permission Denied';
      case PermissionStatus.denied:
        return 'Contacts Permission Required';
      case PermissionStatus.restricted:
        return 'Contacts Access Restricted';
      case PermissionStatus.limited:
        return 'Limited Contacts Access';
      default:
        return 'Contacts Permission Required';
    }
  }

  String get _message {
    switch (permissionStatus) {
      case PermissionStatus.permanentlyDenied:
        return 'You have permanently denied contacts permission. Please enable it in your device settings to use this feature.';
      case PermissionStatus.denied:
        return 'This app needs access to your contacts to display and manage them. Please grant the necessary permissions to continue.';
      case PermissionStatus.restricted:
        return 'Contacts access is restricted by system policy (e.g., parental controls or device management).';
      case PermissionStatus.limited:
        return 'You have granted limited access to contacts. You can manage which contacts to share in your device settings.';
      default:
        return 'This app needs access to your contacts to display and manage them. Please grant the necessary permissions to continue.';
    }
  }

  bool get _showOpenSettings =>
      permissionStatus == PermissionStatus.permanentlyDenied ||
      permissionStatus == PermissionStatus.restricted ||
      permissionStatus == PermissionStatus.limited;
  bool get _showRetry => permissionStatus == PermissionStatus.denied;

  IconData _getIcon() {
    switch (permissionStatus) {
      case PermissionStatus.permanentlyDenied:
      case PermissionStatus.denied:
        return Icons.block;
      case PermissionStatus.restricted:
        return Icons.lock;
      case PermissionStatus.limited:
        return Icons.contact_phone_outlined;
      default:
        return Icons.contact_phone_outlined;
    }
  }

  Color _getIconColor() {
    switch (permissionStatus) {
      case PermissionStatus.permanentlyDenied:
      case PermissionStatus.denied:
        return Colors.red.shade600;
      case PermissionStatus.restricted:
        return Colors.orange.shade600;
      case PermissionStatus.limited:
        return Colors.blue.shade600;
      default:
        return Colors.blue.shade600;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: _getIconColor().withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(_getIcon(), size: 80, color: _getIconColor()),
              ),
              const SizedBox(height: 32),
              Text(
                _title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                _message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.grey.shade700,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 32),
              if (_showOpenSettings) ...[
                ElevatedButton.icon(
                  onPressed: () => AppSettings.openAppSettings(),
                  icon: const Icon(Icons.settings),
                  label: const Text('Open Settings'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
                if (_showRetry) const SizedBox(height: 12),
              ],
              if (_showRetry && onRetry != null)
                OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try Again'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
