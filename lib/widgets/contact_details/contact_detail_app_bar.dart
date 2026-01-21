import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../debug/all_data_debug_view.dart';
import '../../screens/edit_contact_screen.dart';
import '../../screens/vcard_screen.dart';
import '../dialogs/delete_confirmation_dialog.dart';
import '../../utils/ui_helpers.dart';

class ContactDetailAppBar extends StatelessWidget {
  final Contact contact;
  final bool fullSize;
  final double titleOpacity;
  final ValueChanged<bool> onFullSizeToggle;

  const ContactDetailAppBar({
    super.key,
    required this.contact,
    required this.fullSize,
    required this.titleOpacity,
    required this.onFullSizeToggle,
  });

  @override
  Widget build(BuildContext context) {
    final photo = contact.photo;
    final photoData = fullSize
        ? (photo?.fullSize ?? photo?.thumbnail)
        : (photo?.thumbnail ?? photo?.fullSize);
    final actionCount =
        (photo?.thumbnail != null && photo?.fullSize != null ? 1 : 0) +
        1; // PopupMenuButton

    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        background: photoData != null
            ? Image.memory(photoData, fit: BoxFit.cover)
            : Container(
                color: Colors.blue.shade400,
                child: const Center(
                  child: Icon(Icons.person, size: 64, color: Colors.white),
                ),
              ),
      ),
      title: LayoutBuilder(
        builder: (context, constraints) {
          final width =
              MediaQuery.of(context).size.width -
              56 -
              actionCount * 48 -
              16 -
              8;
          return Opacity(
            opacity: titleOpacity,
            child: SizedBox(
              width: width.clamp(0, double.infinity),
              child: Text(
                contact.displayName ?? 'Unnamed',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          );
        },
      ),
      actions: [
        if (photo?.thumbnail != null && photo?.fullSize != null)
          IconButton(
            icon: Icon(fullSize ? Icons.image : Icons.high_quality),
            tooltip: fullSize ? 'Switch to Thumbnail' : 'Switch to Full Size',
            onPressed: () => onFullSizeToggle(!fullSize),
          ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (value) {
            switch (value) {
              case 'edit':
                _handleEdit(context);
                break;
              case 'export_vcard':
                _handleExportVCard(context);
                break;
              case 'debug':
                _handleDebug(context);
                break;
              case 'delete':
                _handleDelete(context);
                break;
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem<String>(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit, size: 20),
                  SizedBox(width: 12),
                  Text('Edit contact'),
                ],
              ),
            ),
            const PopupMenuItem<String>(
              value: 'export_vcard',
              child: Row(
                children: [
                  Icon(Icons.share, size: 20),
                  SizedBox(width: 12),
                  Text('Export to vCard'),
                ],
              ),
            ),
            if (Platform.isAndroid)
              const PopupMenuItem<String>(
                value: 'debug',
                child: Row(
                  children: [
                    Icon(Icons.bug_report, size: 20),
                    SizedBox(width: 12),
                    Text('View debug'),
                  ],
                ),
              ),
            const PopupMenuItem<String>(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, size: 20, color: Colors.red),
                  SizedBox(width: 12),
                  Text('Delete contact', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _handleEdit(BuildContext context) async {
    await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => EditContactScreen(contact: contact)),
    );
    // The parent widget will handle the state update via listener
    // when the contact is updated
  }

  void _handleExportVCard(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VCardScreen(initialContacts: [contact]),
      ),
    );
  }

  void _handleDebug(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AllDataDebugView(contact: contact)),
    );
  }

  Future<void> _handleDelete(BuildContext context) async {
    if (contact.id == null) return;

    final confirmed = await showDeleteConfirmationDialog(
      context,
      title: 'Delete Contact',
      message: 'Delete ${contact.displayName ?? 'this contact'}?',
    );

    if (confirmed != true) return;

    try {
      await FlutterContacts.delete(contact.id!);
      // The parent widget will handle navigation via listener
      // when the contact is deleted
    } catch (e) {
      if (context.mounted) {
        UIHelpers.showError(context, e);
      }
    }
  }
}
