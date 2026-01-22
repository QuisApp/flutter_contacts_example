import 'dart:io';
import 'package:flutter_contacts/models/contact/contact.dart';
import 'package:flutter_contacts/models/contact/contact_property.dart';
import 'package:flutter_contacts/models/contact/contact_properties.dart';
import 'contact_search.dart';

Set<ContactProperty> getProps(
  String mode, {
  String query = '',
  bool shallow = false,
}) {
  final trimmedQuery = query.trim();
  // Shallow loading: just display name + thumbnail (and favorite on Android)
  final shallowBase = <ContactProperty>{ContactProperty.photoThumbnail};
  if (Platform.isAndroid) shallowBase.add(ContactProperty.favorite);
  if (shallow) {
    return shallowBase;
  }

  if (mode == 'everything') {
    if (trimmedQuery.isNotEmpty) {
      return {
        ...ContactProperties.allProperties,
        ContactProperty.photoThumbnail,
      };
    }
    return shallowBase;
  }
  final base = shallowBase;
  if (mode == 'name') base.add(ContactProperty.name);
  if (mode == 'phone') base.add(ContactProperty.phone);
  if (mode == 'email') base.add(ContactProperty.email);
  return base;
}

List<Contact> filterContacts(
  List<Contact> contacts,
  String query,
  String mode,
  bool favoritesOnly,
) {
  var filtered = contacts;
  if (Platform.isAndroid && favoritesOnly) {
    filtered = filtered.where((c) => c.android?.isFavorite == true).toList();
  }
  if (query.isEmpty) return filtered;
  List<ContactSearchResult> results;
  switch (mode) {
    case 'everything':
      results = ContactSearch.searchEverything(query, filtered);
      break;
    case 'name':
      results = ContactSearch.searchByName(query, filtered);
      break;
    case 'phone':
      results = ContactSearch.searchByPhone(query, filtered);
      break;
    case 'email':
      results = ContactSearch.searchByEmail(query, filtered);
      break;
    default:
      return filtered;
  }
  return results.map((r) => r.contact).toList();
}

List<ContactSearchResult>? getSearchResults(
  List<Contact> contacts,
  String query,
  String mode,
  bool favoritesOnly,
) {
  if (query.isEmpty) return null;
  var filtered = contacts;
  if (Platform.isAndroid && favoritesOnly) {
    filtered = filtered.where((c) => c.android?.isFavorite == true).toList();
  }
  switch (mode) {
    case 'everything':
      return ContactSearch.searchEverything(query, filtered);
    case 'name':
      return ContactSearch.searchByName(query, filtered);
    case 'phone':
      return ContactSearch.searchByPhone(query, filtered);
    case 'email':
      return ContactSearch.searchByEmail(query, filtered);
    default:
      return null;
  }
}
