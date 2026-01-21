import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_contacts/models/contact/contact_properties.dart';
import '../utils/ui_helpers.dart';
import 'contact_details_screen.dart';

class SimContactsScreen extends StatefulWidget {
  const SimContactsScreen({super.key});

  @override
  State<SimContactsScreen> createState() => _SimContactsScreenState();
}

class _SimContactsScreenState extends State<SimContactsScreen> {
  List<Contact> _contacts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final contacts = await FlutterContacts.sim.get();
      if (mounted) {
        setState(() {
          _contacts = contacts;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        UIHelpers.showError(context, e);
      }
    }
  }

  Future<void> _open(Contact c) async {
    if (c.id == null) return;
    final properties = Platform.isAndroid
        ? {...ContactProperties.all, ContactProperty.debugData}
        : ContactProperties.all;
    final full = await FlutterContacts.get(c.id!, properties: properties);
    if (full == null || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ContactDetailsScreen(contact: full)),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('SIM Contacts'),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh',
          onPressed: _load,
        ),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _contacts.isEmpty
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.sim_card_outlined,
                  size: 64,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(height: 16),
                Text(
                  Platform.isAndroid
                      ? 'No SIM contacts found'
                      : 'SIM contacts are not supported on this platform',
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 16),
                ),
                if (!Platform.isAndroid) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      'On iOS, you can import SIM contacts manually through Settings > Contacts > Import SIM Contacts',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          )
        : Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                color: Colors.blue.shade900.withValues(alpha: 0.3),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.blue.shade300,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'SIM contacts typically contain only name and phone number. ${_contacts.length} contact${_contacts.length == 1 ? '' : 's'} found.',
                        style: TextStyle(
                          color: Colors.blue.shade200,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: _contacts.length,
                  itemBuilder: (_, i) {
                    final c = _contacts[i];
                    return ListTile(
                      leading: CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.blue.shade400,
                        child: const Icon(
                          Icons.person,
                          size: 24,
                          color: Colors.white,
                        ),
                      ),
                      title: Text(
                        c.displayName ?? 'Unnamed',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      subtitle: c.phones.isNotEmpty
                          ? Text(c.phones.first.number)
                          : null,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _open(c),
                    );
                  },
                ),
              ),
            ],
          ),
  );
}
