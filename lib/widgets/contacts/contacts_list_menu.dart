import 'dart:io';
import 'package:flutter/material.dart';

class ContactsListMenu extends StatelessWidget {
  final VoidCallback onSelect;
  final VoidCallback onRefresh;
  final VoidCallback onAccounts;
  final VoidCallback onGroups;
  final VoidCallback onBlockedNumbers;
  final VoidCallback onSimContacts;
  final VoidCallback onMeCard;
  final VoidCallback onNative;
  final VoidCallback onVCard;
  final VoidCallback onDeleteAll;
  final VoidCallback onCreateRandom;

  const ContactsListMenu({
    super.key,
    required this.onSelect,
    required this.onRefresh,
    required this.onAccounts,
    required this.onGroups,
    required this.onBlockedNumbers,
    required this.onSimContacts,
    required this.onMeCard,
    required this.onNative,
    required this.onVCard,
    required this.onDeleteAll,
    required this.onCreateRandom,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      itemBuilder: (context) => [
        _buildMenuItem(
          value: 'select',
          icon: Icons.check_box_outlined,
          label: 'Select',
        ),
        _buildMenuItem(value: 'refresh', icon: Icons.refresh, label: 'Refresh'),
        _buildDivider(),
        _buildMenuItem(
          value: 'accounts',
          icon: Icons.account_circle,
          label: 'Accounts',
        ),
        _buildMenuItem(value: 'groups', icon: Icons.group, label: 'Groups'),
        _buildDivider(),
        if (Platform.isAndroid)
          _buildMenuItem(
            value: 'blocked_numbers',
            icon: Icons.block,
            label: 'Blocked Numbers',
          ),
        if (Platform.isAndroid)
          _buildMenuItem(
            value: 'sim_contacts',
            icon: Icons.sim_card,
            label: 'SIM Contacts',
          ),
        if (Platform.isIOS || Platform.isAndroid)
          _buildMenuItem(
            value: 'native',
            icon: Icons.open_in_new,
            label: 'Native Dialogs',
          ),
        if (Platform.isMacOS || Platform.isAndroid)
          _buildMenuItem(
            value: 'me_card',
            icon: Icons.person,
            label: 'Me Card',
          ),
        _buildMenuItem(
          value: 'vcard',
          icon: Icons.import_export,
          label: 'vCard Import/Export',
        ),
        _buildDivider(),
        _buildMenuItem(
          value: 'create_random',
          icon: Icons.shuffle,
          label: 'Create Random Contacts',
        ),
        PopupMenuItem(
          value: 'delete_all',
          child: Row(
            children: [
              const Icon(Icons.delete_forever, color: Colors.red),
              const SizedBox(width: 8),
              const Text(
                'Delete All Contacts',
                style: TextStyle(color: Colors.red),
              ),
            ],
          ),
        ),
      ],
      onSelected: (value) {
        switch (value) {
          case 'select':
            onSelect();
            break;
          case 'refresh':
            onRefresh();
            break;
          case 'accounts':
            onAccounts();
            break;
          case 'groups':
            onGroups();
            break;
          case 'blocked_numbers':
            onBlockedNumbers();
            break;
          case 'sim_contacts':
            onSimContacts();
            break;
          case 'me_card':
            onMeCard();
            break;
          case 'native':
            onNative();
            break;
          case 'vcard':
            onVCard();
            break;
          case 'delete_all':
            onDeleteAll();
            break;
          case 'create_random':
            onCreateRandom();
            break;
        }
      },
    );
  }

  PopupMenuItem<String> _buildMenuItem({
    required String value,
    required IconData icon,
    required String label,
  }) {
    return PopupMenuItem(
      value: value,
      child: Row(children: [Icon(icon), const SizedBox(width: 8), Text(label)]),
    );
  }

  PopupMenuItem<String> _buildDivider() {
    return PopupMenuItem(
      enabled: false,
      height: 8,
      child: Divider(height: 0.5, thickness: 0.5, color: Colors.grey.shade700),
    );
  }
}
