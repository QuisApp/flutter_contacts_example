import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/contact/contact.dart';
import 'package:flutter_contacts/models/labels/label.dart';
import 'package:flutter_contacts/models/groups/group.dart';
import 'package:intl/intl.dart';
import 'contact_detail_section_card.dart';

String getLabelText<T extends Enum>(Label<T> label) {
  // If there's a custom label, show it as-is
  if (label.customLabel != null) {
    return label.customLabel!;
  }
  // Otherwise, show the enum name in ALL CAPS (including "other")
  return label.label.name.toUpperCase();
}

Widget buildPrimaryBadge() {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.blue.shade400,
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Text(
      'PRIMARY',
      style: TextStyle(
        color: Colors.white,
        fontSize: 10,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

Widget buildFavoriteSection() {
  return Card(
    margin: const EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(Icons.star, color: Colors.amber, size: 24),
          const SizedBox(width: 12),
          const Text(
            'Favorite',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget buildVoicemailSection() {
  return ContactDetailSectionCard(
    title: 'Send to Voicemail',
    children: const [
      Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(Icons.voicemail, color: Colors.orange),
            SizedBox(width: 8),
            Text('Calls from this contact are sent to voicemail'),
          ],
        ),
      ),
    ],
  );
}

Widget buildNameSection(Contact contact) {
  final name = contact.name!;
  return ContactDetailSectionCard(
    title: 'Name',
    children: [
      if (name.prefix != null)
        ContactDetailRow(label: 'Prefix', value: name.prefix!),
      if (name.first != null)
        ContactDetailRow(label: 'First Name', value: name.first!),
      if (name.middle != null)
        ContactDetailRow(label: 'Middle Name', value: name.middle!),
      if (name.last != null)
        ContactDetailRow(label: 'Last Name', value: name.last!),
      if (name.suffix != null)
        ContactDetailRow(label: 'Suffix', value: name.suffix!),
      if (name.nickname != null)
        ContactDetailRow(label: 'Nickname', value: name.nickname!),
      if (name.previousFamilyName != null)
        ContactDetailRow(
          label: 'Previous Family Name',
          value: name.previousFamilyName!,
        ),
      if (name.phoneticFirst != null)
        ContactDetailRow(
          label: 'Phonetic First Name',
          value: name.phoneticFirst!,
        ),
      if (name.phoneticMiddle != null)
        ContactDetailRow(
          label: 'Phonetic Middle Name',
          value: name.phoneticMiddle!,
        ),
      if (name.phoneticLast != null)
        ContactDetailRow(
          label: 'Phonetic Last Name',
          value: name.phoneticLast!,
        ),
    ],
  );
}

Widget buildPhonesSection(
  Contact contact,
  Map<String, bool> blocked,
  bool canBlock,
  bool loadingBlocked,
  VoidCallback? onBlockAll,
  VoidCallback? onUnblockAll,
) {
  final rows = contact.phones.map((phone) {
    final label = getLabelText(phone.label);
    final isBlocked = canBlock && blocked[phone.number] == true;
    return Row(
      children: [
        Expanded(
          child: ContactDetailRow(
            label: isBlocked ? '$label • Blocked' : label,
            value: phone.number,
            icon: Icons.phone,
            valueStyle: isBlocked
                ? const TextStyle(
                    color: Colors.grey,
                    decoration: TextDecoration.lineThrough,
                  )
                : null,
          ),
        ),
        if (phone.isPrimary == true && Platform.isAndroid)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: buildPrimaryBadge(),
          ),
      ],
    );
  }).toList();

  final children = <Widget>[...rows];

  if (Platform.isAndroid && canBlock && !loadingBlocked) {
    final allBlocked =
        contact.phones.isNotEmpty &&
        contact.phones.every((p) => blocked[p.number] == true);
    final anyBlocked = contact.phones.any((p) => blocked[p.number] == true);

    if (anyBlocked || contact.phones.any((p) => blocked[p.number] != true)) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Center(
            child: TextButton(
              onPressed: allBlocked ? onUnblockAll : onBlockAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                allBlocked ? 'Unblock Numbers' : 'Block Numbers',
                style: TextStyle(
                  fontSize: 14,
                  color: allBlocked
                      ? Colors.blue.shade300
                      : Colors.red.shade400,
                ),
              ),
            ),
          ),
        ),
      );
    }
  }

  return ContactDetailSectionCard(title: 'Phone Numbers', children: children);
}

Widget buildEmailsSection(Contact contact) {
  return ContactDetailSectionCard(
    title: 'Email Addresses',
    children: contact.emails.map((email) {
      final label = getLabelText(email.label);
      return Row(
        children: [
          Expanded(
            child: ContactDetailRow(
              label: label,
              value: email.address,
              icon: Icons.email,
            ),
          ),
          if (email.isPrimary == true && Platform.isAndroid)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: buildPrimaryBadge(),
            ),
        ],
      );
    }).toList(),
  );
}

Widget buildAddressesSection(Contact contact) {
  return ContactDetailSectionCard(
    title: 'Addresses',
    children: contact.addresses.map((address) {
      final label = getLabelText(address.label);
      final hasComponents =
          address.street != null ||
          address.city != null ||
          address.state != null ||
          address.postalCode != null ||
          address.country != null ||
          address.isoCountryCode != null ||
          address.subAdministrativeArea != null ||
          address.subLocality != null ||
          address.poBox != null ||
          address.neighborhood != null;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ContactDetailRow(
            label: label,
            value: address.formatted ?? '',
            icon: Icons.location_on,
          ),
          if (hasComponents) ...[
            // Visual separator line
            Padding(
              padding: const EdgeInsets.only(left: 28, top: 4, bottom: 8),
              child: Container(height: 1, color: Colors.grey.shade700),
            ),
            // Nested components with indentation
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (address.street != null)
                    _buildNestedAddressRow('Street', address.street!),
                  if (address.city != null)
                    _buildNestedAddressRow('City', address.city!),
                  if (address.state != null)
                    _buildNestedAddressRow('State', address.state!),
                  if (address.postalCode != null)
                    _buildNestedAddressRow('Postal Code', address.postalCode!),
                  if (address.country != null)
                    _buildNestedAddressRow('Country', address.country!),
                  if (address.isoCountryCode != null &&
                      (Platform.isIOS || Platform.isMacOS))
                    _buildNestedAddressRow(
                      'ISO Country Code',
                      address.isoCountryCode!,
                    ),
                  if (address.subAdministrativeArea != null &&
                      (Platform.isIOS || Platform.isMacOS))
                    _buildNestedAddressRow(
                      'Sub Administrative Area',
                      address.subAdministrativeArea!,
                    ),
                  if (address.subLocality != null &&
                      (Platform.isIOS || Platform.isMacOS))
                    _buildNestedAddressRow(
                      'Sub Locality',
                      address.subLocality!,
                    ),
                  if (address.poBox != null && Platform.isAndroid)
                    _buildNestedAddressRow('PO Box', address.poBox!),
                  if (address.neighborhood != null && Platform.isAndroid)
                    _buildNestedAddressRow(
                      'Neighborhood',
                      address.neighborhood!,
                    ),
                ],
              ),
            ),
          ],
        ],
      );
    }).toList(),
  );
}

Widget _buildNestedAddressRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Small bullet or connector
        Padding(
          padding: const EdgeInsets.only(top: 8, right: 8),
          child: Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade500,
              shape: BoxShape.circle,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade300),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget buildOrganizationsSection(Contact contact) {
  return ContactDetailSectionCard(
    title: 'Organizations',
    children: contact.organizations.map((org) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (org.name != null)
            ContactDetailRow(label: 'Company', value: org.name!),
          if (org.departmentName != null)
            ContactDetailRow(label: 'Department', value: org.departmentName!),
          if (org.jobTitle != null)
            ContactDetailRow(label: 'Title', value: org.jobTitle!),
          if (org.phoneticName != null)
            ContactDetailRow(
              label: 'Phonetic Organization Name',
              value: org.phoneticName!,
            ),
          if (org.jobDescription != null && Platform.isAndroid)
            ContactDetailRow(
              label: 'Job Description',
              value: org.jobDescription!,
            ),
          if (org.symbol != null && Platform.isAndroid)
            ContactDetailRow(label: 'Symbol', value: org.symbol!),
          if (org.officeLocation != null && Platform.isAndroid)
            ContactDetailRow(
              label: 'Office Location',
              value: org.officeLocation!,
            ),
        ],
      );
    }).toList(),
  );
}

Widget buildWebsitesSection(Contact contact) {
  return ContactDetailSectionCard(
    title: 'Websites',
    children: contact.websites
        .map(
          (website) => ContactDetailRow(
            label: getLabelText(website.label),
            value: website.url,
            icon: Icons.language,
          ),
        )
        .toList(),
  );
}

Widget buildSocialMediaSection(Contact contact) {
  return ContactDetailSectionCard(
    title: 'Social Media',
    children: contact.socialMedias
        .map(
          (social) => ContactDetailRow(
            label: getLabelText(social.label),
            value: social.username,
            icon: Icons.person,
          ),
        )
        .toList(),
  );
}

Widget buildEventsSection(Contact contact) {
  return ContactDetailSectionCard(
    title: 'Events',
    children: contact.events.map((event) {
      // Create a DateTime object for formatting (using current year if year is null)
      final date = DateTime(
        event.year ?? DateTime.now().year,
        event.month,
        event.day,
      );
      final formattedDate = event.year != null
          ? DateFormat('MMM d, y').format(date)
          : DateFormat('MMM d').format(date);
      return ContactDetailRow(
        label: getLabelText(event.label),
        value: formattedDate,
        icon: Icons.calendar_today,
      );
    }).toList(),
  );
}

Widget buildRelationsSection(Contact contact) {
  return ContactDetailSectionCard(
    title: 'Relations',
    children: contact.relations
        .map(
          (relation) => ContactDetailRow(
            label: getLabelText(relation.label),
            value: relation.name,
            icon: Icons.people,
          ),
        )
        .toList(),
  );
}

Widget buildNotesSection(Contact contact) {
  return ContactDetailSectionCard(
    title: 'Notes',
    children: contact.notes.map((note) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: SizedBox(
          width: double.infinity,
          child: Text(note.note, style: const TextStyle(color: Colors.white70)),
        ),
      );
    }).toList(),
  );
}

Widget buildAccountsSection(Contact contact) {
  return ContactDetailSectionCard(
    title: 'Accounts',
    children: contact.metadata!.accounts
        .map(
          (account) => ContactDetailRow(
            label: account.type.toUpperCase(),
            value: account.name,
            icon: Icons.account_circle,
          ),
        )
        .toList(),
  );
}

Widget buildLastUpdatedSection(Contact contact) {
  final date = DateTime.fromMillisecondsSinceEpoch(
    contact.android!.lastUpdatedTimestamp!,
  );
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final dateOnly = DateTime(date.year, date.month, date.day);
  final diff = today.difference(dateOnly).inDays;
  final time = DateFormat('h:mm a').format(date);
  final formatted = diff == 0
      ? 'Today at $time'
      : diff == 1
      ? 'Yesterday at $time'
      : '${DateFormat('MMM d, y').format(date)} at $time';

  return ContactDetailSectionCard(
    title: 'Last Updated',
    children: [
      ContactDetailRow(
        label: 'Timestamp',
        value: formatted,
        icon: Icons.access_time,
      ),
    ],
  );
}

Widget buildGroupsSection(List<Group> groups, bool loading) {
  if (loading) {
    return ContactDetailSectionCard(
      title: 'Groups',
      children: const [
        Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
    );
  }
  if (groups.isEmpty) {
    return const SizedBox.shrink();
  }
  return ContactDetailSectionCard(
    title: 'Groups',
    children: groups.map((group) {
      return ContactDetailRow(
        label: group.account != null ? group.account!.name : 'Default',
        value: group.name,
        icon: Icons.group,
      );
    }).toList(),
  );
}

Widget buildIdentifiersSection(Contact contact) {
  final identifiers = contact.android?.identifiers;
  if (identifiers == null || !identifiers.isNotEmpty) {
    return const SizedBox.shrink();
  }

  final children = <Widget>[];

  // Lookup Key
  if (identifiers.lookupKey != null) {
    children.add(
      ContactDetailRow(
        label: 'Lookup Key',
        value: identifiers.lookupKey!,
        icon: Icons.vpn_key,
        valueStyle: TextStyle(fontSize: 14, color: Colors.grey.shade300),
      ),
    );
  }

  // Raw Contacts
  if (identifiers.rawContacts.isNotEmpty) {
    children.add(
      Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: Text(
          'Raw Contacts',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade500,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );

    for (var i = 0; i < identifiers.rawContacts.length; i++) {
      final rawContact = identifiers.rawContacts[i];
      final isLast = i == identifiers.rawContacts.length - 1;

      children.add(
        Container(
          margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey.shade800.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Colors.grey.shade700.withValues(alpha: 0.5),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (rawContact.rawContactId != null)
                ContactDetailRow(
                  label: 'Raw Contact ID',
                  value: rawContact.rawContactId!,
                  icon: Icons.tag,
                  valueStyle: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade300,
                  ),
                ),
              if (rawContact.sourceId != null) ...[
                if (rawContact.rawContactId != null) const SizedBox(height: 8),
                ContactDetailRow(
                  label: 'Source ID',
                  value: rawContact.sourceId!,
                  icon: Icons.link,
                  valueStyle: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade300,
                  ),
                ),
              ],
              if (rawContact.account != null) ...[
                if (rawContact.rawContactId != null ||
                    rawContact.sourceId != null)
                  const SizedBox(height: 8),
                ContactDetailRow(
                  label: rawContact.account!.type.toUpperCase(),
                  value: rawContact.account!.name,
                  icon: Icons.account_circle,
                  valueStyle: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade300,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }
  }

  return ContactDetailSectionCard(title: 'Identifiers', children: children);
}
