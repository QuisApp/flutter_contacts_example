import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/contact/contact.dart';
import '../widgets/contact_details/contact_detail_sections.dart';
import '../widgets/contact_details/contact_detail_section_card.dart';

/// A read-only screen for displaying the user's profile / Me Card.
class MeCardScreen extends StatefulWidget {
  final Contact contact;
  const MeCardScreen({super.key, required this.contact});

  @override
  State<MeCardScreen> createState() => _MeCardScreenState();
}

class _MeCardScreenState extends State<MeCardScreen> {
  bool _fullSize = true;
  final _scrollController = ScrollController();
  double _titleOpacity = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateOpacity);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateOpacity);
    _scrollController.dispose();
    super.dispose();
  }

  void _updateOpacity() {
    const h = 200.0 - kToolbarHeight;
    final opacity = (_scrollController.offset / h).clamp(0.0, 1.0);
    if ((_titleOpacity - opacity).abs() > 0.01) {
      setState(() => _titleOpacity = opacity);
    }
  }

  String get _displayName {
    final contact = widget.contact;
    // Try displayName first
    if (contact.displayName != null && contact.displayName!.isNotEmpty) {
      return contact.displayName!;
    }
    // Fallback to name components
    final name = contact.name;
    if (name != null) {
      final parts = [
        name.first,
        name.middle,
        name.last,
      ].where((p) => p != null && p.isNotEmpty).toList();
      if (parts.isNotEmpty) return parts.join(' ');
    }
    // Fallback to organization
    if (contact.organizations.isNotEmpty) {
      final org = contact.organizations.first;
      if (org.name != null && org.name!.isNotEmpty) {
        return org.name!;
      }
    }
    // Fallback to email
    if (contact.emails.isNotEmpty) {
      return contact.emails.first.address;
    }
    // Fallback to phone
    if (contact.phones.isNotEmpty) {
      return contact.phones.first.number;
    }
    return 'Me';
  }

  @override
  Widget build(BuildContext context) {
    final contact = widget.contact;
    final photo = contact.photo;
    final photoData = _fullSize
        ? (photo?.fullSize ?? photo?.thumbnail)
        : (photo?.thumbnail ?? photo?.fullSize);
    final hasMultiplePhotoSizes =
        photo?.thumbnail != null && photo?.fullSize != null;

    return Scaffold(
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: photoData != null
                  ? Image.memory(photoData, fit: BoxFit.cover)
                  : Container(
                      color: Colors.teal.shade400,
                      child: const Center(
                        child: Icon(
                          Icons.person,
                          size: 64,
                          color: Colors.white,
                        ),
                      ),
                    ),
            ),
            title: Opacity(
              opacity: _titleOpacity,
              child: Text(
                _displayName,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            actions: [
              if (hasMultiplePhotoSizes)
                IconButton(
                  icon: Icon(_fullSize ? Icons.image : Icons.high_quality),
                  tooltip: _fullSize
                      ? 'Switch to Thumbnail'
                      : 'Switch to Full Size',
                  onPressed: () => setState(() => _fullSize = !_fullSize),
                ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with "Me" badge
                  Center(
                    child: Column(
                      children: [
                        Text(
                          _displayName,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.teal.shade400.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.teal.shade400,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.person,
                                size: 16,
                                color: Colors.teal.shade300,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                Platform.isAndroid
                                    ? 'Device Owner Profile'
                                    : 'Me Card',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.teal.shade300,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_hasNameFields()) buildNameSection(contact),
                  if (contact.phones.isNotEmpty)
                    buildPhonesSection(contact, {}, false, false, () {}, () {}),
                  if (contact.emails.isNotEmpty) buildEmailsSection(contact),
                  if (contact.addresses.isNotEmpty)
                    buildAddressesSection(contact),
                  if (contact.organizations.isNotEmpty)
                    buildOrganizationsSection(contact),
                  if (contact.websites.isNotEmpty)
                    buildWebsitesSection(contact),
                  if (contact.socialMedias.isNotEmpty)
                    buildSocialMediaSection(contact),
                  if (contact.events.isNotEmpty) buildEventsSection(contact),
                  if (contact.relations.isNotEmpty)
                    buildRelationsSection(contact),
                  if (contact.notes.isNotEmpty) buildNotesSection(contact),
                  if (contact.metadata?.accounts.isNotEmpty == true)
                    buildAccountsSection(contact),
                  if (contact.android?.lastUpdatedTimestamp != null)
                    buildLastUpdatedSection(contact),
                  // Debug section for Android
                  if (Platform.isAndroid && contact.android?.debugData != null)
                    _buildDebugSection(contact),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _hasNameFields() {
    final name = widget.contact.name;
    if (name == null) return false;
    return name.prefix != null ||
        name.first != null ||
        name.middle != null ||
        name.last != null ||
        name.suffix != null ||
        name.nickname != null ||
        name.previousFamilyName != null ||
        name.phoneticFirst != null ||
        name.phoneticMiddle != null ||
        name.phoneticLast != null;
  }

  Widget _buildDebugSection(Contact contact) {
    return ContactDetailSectionCard(
      title: 'Debug Data',
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey.shade800.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDebugRow('ID', contact.id ?? 'null'),
              _buildDebugRow('Display Name', contact.displayName ?? 'null'),
              if (contact.android?.debugData != null)
                ...contact.android!.debugData!.entries.map(
                  (e) => _buildDebugRow(
                    e.key,
                    e.value?.toString() ?? 'null',
                    isNested: true,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDebugRow(String label, String value, {bool isNested = false}) {
    return Padding(
      padding: EdgeInsets.only(left: isNested ? 16 : 0, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade400,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade300,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
