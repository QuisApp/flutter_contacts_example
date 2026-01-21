import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../utils/ui_helpers.dart';
import '../widgets/dialogs/delete_confirmation_dialog.dart';

class BlockedNumbersScreen extends StatefulWidget {
  const BlockedNumbersScreen({super.key});

  @override
  State<BlockedNumbersScreen> createState() => _BlockedNumbersScreenState();
}

class _BlockedNumbersScreenState extends State<BlockedNumbersScreen> {
  List<String> _numbers = [];
  bool _loading = true;
  bool _supported = false;

  @override
  void initState() {
    super.initState();
    _checkAndLoad();
  }

  Future<void> _checkAndLoad() async {
    if (!Platform.isAndroid) {
      setState(() {
        _loading = false;
        _supported = false;
      });
      return;
    }
    final canBlock = await FlutterContacts.blockedNumbers.isAvailable();
    setState(() => _supported = canBlock);
    if (canBlock) {
      await _load();
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final phones = await FlutterContacts.blockedNumbers.getAll();
      if (mounted) {
        setState(() {
          _numbers = phones.map((p) => p.number).toList();
          _loading = false;
        });
      }
    } catch (_) {
      // If getAll fails, treat as unavailable (don't show error - warning message will be shown)
      if (mounted) {
        setState(() {
          _supported = false;
          _loading = false;
        });
      }
    }
  }

  Future<void> _unblock(String num) async {
    if (!_supported) return;
    try {
      await FlutterContacts.blockedNumbers.unblock(num);
      if (mounted) {
        await _load();
      }
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, e);
      }
    }
  }

  Future<void> _unblockAll() async {
    if (_numbers.isEmpty) {
      return;
    }
    final confirmed = await showDeleteConfirmationDialog(
      context,
      title: 'Unblock All Numbers',
      message:
          'Are you sure you want to unblock all ${_numbers.length} numbers?',
      confirmText: 'Unblock All',
      isDestructive: false,
    );
    if (confirmed == true) {
      try {
        await FlutterContacts.blockedNumbers.unblockAll(_numbers);
        if (mounted) {
          await _load();
        }
      } catch (e) {
        if (mounted) {
          UIHelpers.showError(context, e);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Platform.isAndroid) {
      return Scaffold(
        appBar: AppBar(title: const Text('Blocked Numbers')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Blocking numbers is only supported on Android.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
          ),
        ),
      );
    }
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Blocked Numbers')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (!_supported) {
      return Scaffold(
        appBar: AppBar(title: const Text('Blocked Numbers')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.block, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                const Text(
                  'Blocking Not Available',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Blocking numbers requires this app to be set as the default dialer app in Android settings.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () async {
                    try {
                      await FlutterContacts.blockedNumbers
                          .openDefaultAppSettings();
                    } catch (_) {
                      if (context.mounted) {
                        UIHelpers.showInfo(
                          context,
                          'Please go to Settings → Apps → Default apps → Phone app manually',
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.settings),
                  label: const Text('Open Default App Settings'),
                  style: ElevatedButton.styleFrom(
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
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Blocked Numbers'),
        actions: [
          if (_numbers.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Unblock All',
              onPressed: _unblockAll,
            ),
        ],
      ),
      body: _numbers.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'You can block numbers from the contact details or edit screens.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ),
            )
          : ListView.builder(
              itemCount: _numbers.length,
              itemBuilder: (_, i) {
                final num = _numbers[i];
                return ListTile(
                  leading: const Icon(Icons.block, color: Colors.red),
                  title: Text(num, style: const TextStyle(fontSize: 16)),
                  trailing: IconButton(
                    icon: const Icon(Icons.block_outlined, color: Colors.blue),
                    tooltip: 'Unblock',
                    onPressed: () => _unblock(num),
                  ),
                  onTap: () => _unblock(num),
                );
              },
            ),
    );
  }
}
