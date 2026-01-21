import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_contacts/models/contact/contact_properties.dart';
import 'contact_prefill_bottom_sheet.dart';

class NativeScreen extends StatefulWidget {
  const NativeScreen({super.key});

  @override
  State<NativeScreen> createState() => _NativeScreenState();
}

class _NativeScreenState extends State<NativeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Contact? _contact;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() {
      _loading = true;
      _contact = null;
    });
    try {
      final contactId = await FlutterContacts.native.showPicker();
      if (contactId != null && mounted) {
        final picked = await FlutterContacts.get(
          contactId,
          properties: ContactProperties.all,
        );
        if (mounted) {
          setState(() {
            _contact = picked;
            _loading = false;
          });
        }
      } else if (mounted) {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _view() async {
    if (_contact == null) return;
    setState(() => _loading = true);
    try {
      final id = _contact!.id;
      if (id == null) throw Exception('Contact ID is null');
      await FlutterContacts.native.showViewer(id);
      if (mounted) {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _edit() async {
    if (_contact == null) return;
    setState(() => _loading = true);
    try {
      final id = _contact!.id;
      if (id == null) throw Exception('Contact ID is null');
      final updatedId = await FlutterContacts.native.showEditor(id);
      if (mounted) {
        setState(() => _loading = false);
        if (updatedId != null) {
          final updated = await FlutterContacts.get(
            updatedId,
            properties: ContactProperties.all,
          );
          if (mounted && updated != null) {
            setState(() => _contact = updated);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _createEmpty() async {
    setState(() => _loading = true);
    try {
      final createdId = await FlutterContacts.native.showCreator();
      if (createdId != null) {
        // Contact was created, could fetch it here if needed
      }
      if (mounted) {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _createPrefilled() async {
    final result = await showModalBottomSheet<Contact?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ContactPrefillBottomSheet(),
    );
    if (result != null && mounted) {
      setState(() => _loading = true);
      try {
        final createdId = await FlutterContacts.native.showCreator(
          contact: result,
        );
        if (createdId != null) {
          // Contact was created, could fetch it here if needed
        }
        if (mounted) {
          setState(() => _loading = false);
        }
      } catch (e) {
        if (mounted) {
          setState(() => _loading = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Native Dialogs'),
      bottom: TabBar(
        controller: _tabController,
        tabs: const [
          Tab(text: 'Existing Contacts'),
          Tab(text: 'New Contact'),
        ],
      ),
    ),
    body: TabBarView(
      controller: _tabController,
      children: [_existingTab(), _newTab()],
    ),
  );

  Widget _existingTab() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_contact == null) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.contacts, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    'Pick a Contact',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Select a contact to view or edit',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _loading ? null : _pick,
                      icon: const Icon(Icons.search),
                      label: const Text('Open Contact Picker'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_contact != null) ...[
          OutlinedButton.icon(
            onPressed: _loading ? null : _pick,
            icon: const Icon(Icons.search),
            label: const Text('Pick a Different Contact'),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.blue.shade400,
                        backgroundImage: _contact!.photo?.fullSize != null
                            ? MemoryImage(_contact!.photo!.fullSize!)
                            : null,
                        child: _contact!.photo?.fullSize == null
                            ? const Icon(
                                Icons.person,
                                size: 30,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _contact!.displayName ?? 'No Name',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            if (_contact!.phones.isNotEmpty)
                              Text(
                                _contact!.phones.first.number,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            if (_contact!.emails.isNotEmpty)
                              Text(
                                _contact!.emails.first.address,
                                style: Theme.of(context).textTheme.bodySmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _loading ? null : _view,
                          icon: const Icon(Icons.visibility),
                          label: const Text('View'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _loading ? null : _edit,
                          icon: const Icon(Icons.edit),
                          label: const Text('Edit'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.primary,
                            foregroundColor: Theme.of(
                              context,
                            ).colorScheme.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_loading) ...[
          const SizedBox(height: 24),
          const Center(child: CircularProgressIndicator()),
        ],
      ],
    ),
  );

  Widget _newTab() => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.person_add, size: 48),
                const SizedBox(height: 16),
                Text(
                  'Create New Contact',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Open the native contact creator with an empty form or pre-fill contact information',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _createEmpty,
                    icon: const Icon(Icons.add),
                    label: const Text('Create Empty Contact'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _loading ? null : _createPrefilled,
                    icon: const Icon(Icons.edit_note),
                    label: const Text('Pre-fill & Create Contact'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_loading) ...[
          const SizedBox(height: 24),
          const Center(child: CircularProgressIndicator()),
        ],
      ],
    ),
  );
}
