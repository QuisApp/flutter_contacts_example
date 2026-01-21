import 'dart:io';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'contact_modifiers.dart';

/// Toggles favorite status for multiple contacts (Android only).
Future<bool> toggleFavoriteForContacts(
  List<String> contactIds,
  bool isFavorite,
) async {
  if (!Platform.isAndroid) {
    return false;
  }
  try {
    final contacts = await FlutterContacts.getAll(
      properties: {ContactProperty.favorite},
      filter: ContactFilter.ids(contactIds),
    );

    final updatedContacts = contacts.map((contact) {
      return ContactModifiers.setFavorite(contact, isFavorite);
    }).toList();

    await FlutterContacts.updateAll(updatedContacts);
    return true;
  } catch (e) {
    return false;
  }
}

/// Adds multiple contacts to a group.
Future<bool> addContactsToGroup(List<String> contactIds, String groupId) async {
  try {
    await FlutterContacts.groups.addContacts(
      groupId: groupId,
      contactIds: contactIds,
    );
    return true;
  } catch (e) {
    return false;
  }
}

/// Removes multiple contacts from a group.
Future<bool> removeContactsFromGroup(
  List<String> contactIds,
  String groupId,
) async {
  try {
    await FlutterContacts.groups.removeContacts(
      groupId: groupId,
      contactIds: contactIds,
    );
    return true;
  } catch (e) {
    return false;
  }
}

/// Sets the same organization for multiple contacts.
Future<bool> setOrganizationForContacts(
  List<String> contactIds,
  Organization organization,
) async {
  try {
    final contacts = await FlutterContacts.getAll(
      properties: {ContactProperty.organization},
      filter: ContactFilter.ids(contactIds),
    );

    final updatedContacts = contacts.map((contact) {
      // Replace all organizations with the new one
      return ContactModifiers.updateOrganizations(contact, [organization]);
    }).toList();

    await FlutterContacts.updateAll(updatedContacts);
    return true;
  } catch (e) {
    return false;
  }
}

/// Adds a website to multiple contacts.
Future<bool> addWebsiteToContacts(
  List<String> contactIds,
  Website website,
) async {
  try {
    final contacts = await FlutterContacts.getAll(
      properties: {ContactProperty.website},
      filter: ContactFilter.ids(contactIds),
    );

    final updatedContacts = contacts.map((contact) {
      return ContactModifiers.addWebsite(contact, website);
    }).toList();

    await FlutterContacts.updateAll(updatedContacts);
    return true;
  } catch (e) {
    return false;
  }
}

/// Sets the same ringtone for multiple contacts (Android only).
Future<bool> setRingtoneForContacts(
  List<String> contactIds,
  String? ringtoneUri,
) async {
  if (!Platform.isAndroid) {
    return false;
  }
  try {
    final contacts = await FlutterContacts.getAll(
      properties: {ContactProperty.ringtone},
      filter: ContactFilter.ids(contactIds),
    );

    final updatedContacts = contacts.map((contact) {
      return ContactModifiers.setCustomRingtone(contact, ringtoneUri);
    }).toList();

    await FlutterContacts.updateAll(updatedContacts);
    return true;
  } catch (e) {
    return false;
  }
}
