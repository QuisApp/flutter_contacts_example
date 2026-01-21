import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../utils/bulk_operations.dart';
import '../utils/ui_helpers.dart';
import '../widgets/dialogs/operation_progress_dialog.dart';

class BulkOperationsScreen extends StatefulWidget {
  final List<String> selectedContactIds;
  const BulkOperationsScreen({super.key, required this.selectedContactIds});

  @override
  State<BulkOperationsScreen> createState() => _BulkOperationsScreenState();
}

class _BulkOperationsScreenState extends State<BulkOperationsScreen> {
  Future<void> _perform(String op) async {
    // Get the Navigator and its overlay context before any async operations
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final overlayContext = navigator.overlay?.context;
    if (overlayContext == null) return;

    Future<bool>? operation;
    String message = '';

    // Get the operation from the dialog
    switch (op) {
      case 'toggle_favorite':
        final result = await _favoriteDialog();
        if (result == null) return;
        operation = result;
        message = 'Marking contacts as favorite...';
        break;
      case 'add_to_group':
        final result = await _addToGroupDialog();
        if (result == null) return;
        operation = result;
        message = 'Adding contacts to group...';
        break;
      case 'remove_from_group':
        final result = await _removeFromGroupDialog();
        if (result == null) return;
        operation = result;
        message = 'Removing contacts from group...';
        break;
      case 'set_organization':
        final result = await _organizationDialog();
        if (result == null) return;
        operation = result;
        message = 'Setting organization...';
        break;
      case 'add_website':
        final result = await _websiteDialog();
        if (result == null) return;
        operation = result;
        message = 'Adding website...';
        break;
      case 'set_ringtone':
        final result = await _ringtoneDialog();
        if (result == null) return;
        operation = result;
        message = 'Setting ringtone...';
        break;
    }

    if (operation == null) return;

    // Pop back to contact list first
    if (mounted) {
      navigator.pop();
    }

    // Wait for the next frame to ensure the pop is complete
    await SchedulerBinding.instance.endOfFrame;

    // Show blocking modal and execute operation using the overlay context
    if (!overlayContext.mounted) return;
    try {
      final success = await showOperationProgressDialog<bool>(
        context: overlayContext,
        message: message,
        operation: operation,
      );
      if (success == true) {
        // Show success message on the contact list screen
        if (overlayContext.mounted) {
          UIHelpers.showSuccess(
            overlayContext,
            'Bulk operation completed successfully',
          );
        }
      }
    } catch (e) {
      // Show error message on the contact list screen
      if (overlayContext.mounted) {
        UIHelpers.showError(overlayContext, e);
      }
    }
  }

  Future<Future<bool>?> _favoriteDialog() async {
    if (!Platform.isAndroid) {
      if (mounted) {
        UIHelpers.showError(context, 'Favorite is only available on Android');
      }
      return null;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Toggle Favorite Status'),
        content: const Text('Mark all selected contacts as favorite?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Mark as Favorite'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      return toggleFavoriteForContacts(widget.selectedContactIds, true);
    }
    return null;
  }

  Future<Future<bool>?> _addToGroupDialog() async {
    try {
      final groups = await FlutterContacts.groups.getAll();
      if (!mounted) return null;

      if (groups.isEmpty) {
        UIHelpers.showError(
          context,
          'No groups available. Create a group first.',
        );
        return null;
      }

      String? selectedGroupId;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (_, setState) => AlertDialog(
            title: const Text('Add to Group'),
            content: SizedBox(
              width: double.maxFinite,
              child: RadioGroup<String>(
                groupValue: selectedGroupId,
                onChanged: (value) {
                  setState(() => selectedGroupId = value);
                },
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    final group = groups[index];
                    if (group.id == null) return const SizedBox.shrink();
                    return ListTile(
                      title: Text(group.name),
                      leading: Radio<String>(value: group.id!),
                      onTap: () {
                        setState(() => selectedGroupId = group.id!);
                      },
                    );
                  },
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: selectedGroupId != null
                    ? () => Navigator.pop(ctx, true)
                    : null,
                child: const Text('Add'),
              ),
            ],
          ),
        ),
      );
      if (confirmed == true && selectedGroupId != null) {
        return addContactsToGroup(widget.selectedContactIds, selectedGroupId!);
      }
      return null;
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, e);
      }
      return null;
    }
  }

  Future<Future<bool>?> _removeFromGroupDialog() async {
    try {
      // Get groups that contain at least one of the selected contacts
      final groupsWithContacts = <String, String>{};

      for (final contactId in widget.selectedContactIds) {
        final contactGroups = await FlutterContacts.groups.getOf(contactId);
        for (final group in contactGroups) {
          if (group.id != null) {
            groupsWithContacts[group.id!] = group.name;
          }
        }
      }

      if (!mounted) return null;

      if (groupsWithContacts.isEmpty) {
        UIHelpers.showError(
          context,
          'Selected contacts are not in any groups.',
        );
        return null;
      }

      String? selectedGroupId;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (_, setState) => AlertDialog(
            title: const Text('Remove from Group'),
            content: SizedBox(
              width: double.maxFinite,
              child: RadioGroup<String>(
                groupValue: selectedGroupId,
                onChanged: (value) {
                  setState(() => selectedGroupId = value);
                },
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: groupsWithContacts.length,
                  itemBuilder: (context, index) {
                    final entry = groupsWithContacts.entries.elementAt(index);
                    return ListTile(
                      title: Text(entry.value),
                      leading: Radio<String>(value: entry.key),
                      onTap: () {
                        setState(() => selectedGroupId = entry.key);
                      },
                    );
                  },
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: selectedGroupId != null
                    ? () => Navigator.pop(ctx, true)
                    : null,
                child: const Text('Remove'),
              ),
            ],
          ),
        ),
      );
      if (confirmed == true && selectedGroupId != null) {
        return removeContactsFromGroup(
          widget.selectedContactIds,
          selectedGroupId!,
        );
      }
      return null;
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, e);
      }
      return null;
    }
  }

  Future<Future<bool>?> _organizationDialog() async {
    final nameController = TextEditingController();
    final jobTitleController = TextEditingController();
    final departmentController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (_, setState) => AlertDialog(
          title: const Text('Set Organization for All Selected'),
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
                  onChanged: (_) => setState(() {}),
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
                  controller: departmentController,
                  decoration: const InputDecoration(
                    labelText: 'Department',
                    hintText: 'e.g., Engineering',
                  ),
                  textCapitalization: TextCapitalization.words,
                  autocorrect: false,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: nameController.text.isNotEmpty
                  ? () {
                      Navigator.pop(ctx, true);
                    }
                  : null,
              child: const Text('Set'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && nameController.text.isNotEmpty) {
      return setOrganizationForContacts(
        widget.selectedContactIds,
        Organization(
          name: nameController.text,
          jobTitle: jobTitleController.text.isEmpty
              ? null
              : jobTitleController.text,
          departmentName: departmentController.text.isEmpty
              ? null
              : departmentController.text,
        ),
      );
    }
    return null;
  }

  Future<Future<bool>?> _websiteDialog() async {
    final urlController = TextEditingController();
    WebsiteLabel initialLabel = WebsiteLabel.homepage;
    WebsiteLabel label = initialLabel.isSupported
        ? initialLabel
        : WebsiteLabel.values.firstWhere(
            (l) => l.isSupported,
            orElse: () => WebsiteLabel.homepage,
          );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (_, setState) => AlertDialog(
          title: const Text('Add Website to All Selected'),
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
                  initialValue: label,
                  decoration: const InputDecoration(labelText: 'Label'),
                  items: WebsiteLabel.values
                      .where((l) => l.isSupported)
                      .map(
                        (l) => DropdownMenuItem(
                          value: l,
                          child: Text(l.name.toUpperCase()),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => label = v);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: urlController.text.isNotEmpty
                  ? () {
                      Navigator.pop(ctx, true);
                    }
                  : null,
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && urlController.text.isNotEmpty) {
      return addWebsiteToContacts(
        widget.selectedContactIds,
        Website(url: urlController.text, label: Label(label)),
      );
    }
    return null;
  }

  Future<Future<bool>?> _ringtoneDialog() async {
    if (!Platform.isAndroid) {
      if (mounted) {
        UIHelpers.showError(context, 'Ringtone is only available on Android');
      }
      return null;
    }
    try {
      final ringtoneUri = await FlutterContacts.ringtones.pick(
        RingtoneType.ringtone,
      );
      if (ringtoneUri == null) {
        return null; // User cancelled
      }
      return setRingtoneForContacts(widget.selectedContactIds, ringtoneUri);
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, e);
      }
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        'Bulk Operations (${widget.selectedContactIds.length} contacts)',
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (Platform.isAndroid) ...[
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.star),
              title: const Text('Mark as Favorite'),
              subtitle: const Text(
                'Mark all selected contacts as favorite (Android only)',
              ),
              onTap: () => _perform('toggle_favorite'),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.group_add),
            title: const Text('Add to Group'),
            subtitle: const Text('Add all selected contacts to a group'),
            onTap: () => _perform('add_to_group'),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.group_remove),
            title: const Text('Remove from Group'),
            subtitle: const Text('Remove all selected contacts from a group'),
            onTap: () => _perform('remove_from_group'),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.business),
            title: const Text('Set Organization'),
            subtitle: const Text(
              'Set the same company/organization for all selected contacts',
            ),
            onTap: () => _perform('set_organization'),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Add Website'),
            subtitle: const Text(
              'Add the same website URL to all selected contacts',
            ),
            onTap: () => _perform('add_website'),
          ),
        ),
        if (Platform.isAndroid) ...[
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.music_note),
              title: const Text('Set Ringtone'),
              subtitle: const Text(
                'Set the same ringtone for all selected contacts (Android only)',
              ),
              onTap: () => _perform('set_ringtone'),
            ),
          ),
        ],
      ],
    ),
  );
}
