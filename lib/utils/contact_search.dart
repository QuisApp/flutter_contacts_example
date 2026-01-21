import 'package:flutter_contacts/models/contact/contact.dart';
import 'package:intl/intl.dart';

class ContactSearchResult {
  final Contact contact;
  final List<SearchSnippet> snippets;
  ContactSearchResult({required this.contact, required this.snippets});
}

class SearchSnippet {
  final String field;
  final String text;
  final int matchStart;
  final int matchLength;
  SearchSnippet({
    required this.field,
    required this.text,
    required this.matchStart,
    required this.matchLength,
  });
}

class ContactSearch {
  static List<ContactSearchResult> searchEverything(
    String query,
    List<Contact> contacts,
  ) {
    if (query.isEmpty) {
      return contacts
          .map((c) => ContactSearchResult(contact: c, snippets: []))
          .toList();
    }
    final q = query.toLowerCase();
    final results = <ContactSearchResult>[];
    for (final c in contacts) {
      final snippets = <SearchSnippet>[];
      _addMatch(snippets, c.displayName, 'Name', q);
      if (c.name != null) {
        final n = c.name!;
        _addMatch(snippets, n.first, 'Given Name', q);
        _addMatch(snippets, n.last, 'Family Name', q);
        _addMatch(snippets, n.middle, 'Middle Name', q);
        _addMatch(snippets, n.prefix, 'Prefix', q);
        _addMatch(snippets, n.suffix, 'Suffix', q);
        _addMatch(snippets, n.nickname, 'Nickname', q);
      }
      for (final p in c.phones) {
        _addMatch(snippets, p.number, 'Phone', q);
      }
      for (final e in c.emails) {
        _addMatch(snippets, e.address, 'Email', q);
      }
      for (final a in c.addresses) {
        // First check individual components
        final componentMatches = <SearchSnippet>[];
        _addMatch(componentMatches, a.street, 'Address: Street', q);
        _addMatch(componentMatches, a.city, 'Address: City', q);
        _addMatch(componentMatches, a.state, 'Address: State', q);
        _addMatch(componentMatches, a.postalCode, 'Address: Postal Code', q);
        _addMatch(componentMatches, a.country, 'Address: Country', q);

        if (componentMatches.isNotEmpty) {
          // If any component matches, use those matches
          snippets.addAll(componentMatches);
        } else {
          // If no component matches, check the formatted address
          _addMatch(snippets, a.formatted, 'Address', q);
        }
      }
      for (final o in c.organizations) {
        _addMatch(snippets, o.name, 'Organization: Company', q);
        _addMatch(snippets, o.jobTitle, 'Organization: Title', q);
        _addMatch(snippets, o.departmentName, 'Organization: Department', q);
        _addMatch(
          snippets,
          o.jobDescription,
          'Organization: Job Description',
          q,
        );
      }
      for (final w in c.websites) {
        _addMatch(snippets, w.url, 'Website', q);
      }
      for (final s in c.socialMedias) {
        _addMatch(snippets, s.username, 'Social Media', q);
      }
      for (final e in c.events) {
        final text = e.year != null
            ? DateFormat('MMM d, y').format(DateTime(e.year!, e.month, e.day))
            : DateFormat(
                'MMM d',
              ).format(DateTime(DateTime.now().year, e.month, e.day));
        _addMatch(snippets, text, 'Event', q);
      }
      for (final r in c.relations) {
        _addMatch(snippets, r.name, 'Relation', q);
      }
      for (final n in c.notes) {
        _addMatch(snippets, n.note, 'Note', q);
      }
      if (snippets.isNotEmpty) {
        snippets.sort(
          (a, b) => _priority(a.field).compareTo(_priority(b.field)),
        );
        results.add(
          ContactSearchResult(contact: c, snippets: snippets.take(1).toList()),
        );
      }
    }
    results.sort((a, b) {
      final aName = a.snippets.any(
        (s) =>
            s.field == 'Name' ||
            s.field.startsWith('Given') ||
            s.field.startsWith('Family'),
      );
      final bName = b.snippets.any(
        (s) =>
            s.field == 'Name' ||
            s.field.startsWith('Given') ||
            s.field.startsWith('Family'),
      );
      if (aName && !bName) return -1;
      if (!aName && bName) return 1;
      final aPrimary = a.snippets.any(
        (s) => s.field == 'Phone' || s.field == 'Email',
      );
      final bPrimary = b.snippets.any(
        (s) => s.field == 'Phone' || s.field == 'Email',
      );
      if (aPrimary && !bPrimary) return -1;
      if (!aPrimary && bPrimary) return 1;
      return 0;
    });
    return results;
  }

  static List<ContactSearchResult> searchByName(
    String query,
    List<Contact> contacts,
  ) {
    if (query.isEmpty) {
      return contacts
          .map((c) => ContactSearchResult(contact: c, snippets: []))
          .toList();
    }
    final q = query.toLowerCase();
    final results = <ContactSearchResult>[];
    for (final c in contacts) {
      final snippets = <SearchSnippet>[];
      _addMatch(snippets, c.displayName, 'Name', q);
      if (c.name != null) {
        final n = c.name!;
        _addMatch(snippets, n.first, 'Given Name', q);
        _addMatch(snippets, n.last, 'Family Name', q);
        _addMatch(snippets, n.middle, 'Middle Name', q);
        _addMatch(snippets, n.prefix, 'Prefix', q);
        _addMatch(snippets, n.suffix, 'Suffix', q);
        _addMatch(snippets, n.nickname, 'Nickname', q);
      }
      if (snippets.isNotEmpty) {
        snippets.sort(
          (a, b) => a.field == 'Name' ? -1 : (b.field == 'Name' ? 1 : 0),
        );
        results.add(
          ContactSearchResult(contact: c, snippets: snippets.take(1).toList()),
        );
      }
    }
    return results;
  }

  static List<ContactSearchResult> searchByPhone(
    String query,
    List<Contact> contacts,
  ) {
    if (query.isEmpty) {
      return contacts
          .map((c) => ContactSearchResult(contact: c, snippets: []))
          .toList();
    }
    final q = query.toLowerCase();
    final results = <ContactSearchResult>[];
    for (final c in contacts) {
      for (final p in c.phones) {
        final m = _find(q, p.number);
        if (m != null) {
          final s = _snippet(p.number, m.start, m.length);
          results.add(
            ContactSearchResult(
              contact: c,
              snippets: [
                SearchSnippet(
                  field: 'Phone',
                  text: s.snippet,
                  matchStart: s.adjusted,
                  matchLength: m.length,
                ),
              ],
            ),
          );
          break;
        }
      }
    }
    return results;
  }

  static List<ContactSearchResult> searchByEmail(
    String query,
    List<Contact> contacts,
  ) {
    if (query.isEmpty) {
      return contacts
          .map((c) => ContactSearchResult(contact: c, snippets: []))
          .toList();
    }
    final q = query.toLowerCase();
    final results = <ContactSearchResult>[];
    for (final c in contacts) {
      for (final e in c.emails) {
        final m = _find(q, e.address);
        if (m != null) {
          final s = _snippet(e.address, m.start, m.length);
          results.add(
            ContactSearchResult(
              contact: c,
              snippets: [
                SearchSnippet(
                  field: 'Email',
                  text: s.snippet,
                  matchStart: s.adjusted,
                  matchLength: m.length,
                ),
              ],
            ),
          );
          break;
        }
      }
    }
    return results;
  }

  static void _addMatch(
    List<SearchSnippet> snippets,
    String? value,
    String field,
    String query,
  ) {
    if (value == null || value.isEmpty) return;
    final m = _find(query, value);
    if (m != null) {
      final s = _snippet(value, m.start, m.length);
      snippets.add(
        SearchSnippet(
          field: field,
          text: s.snippet,
          matchStart: s.adjusted,
          matchLength: m.length,
        ),
      );
    }
  }

  static _Match? _find(String query, String text) {
    final idx = text.toLowerCase().indexOf(query);
    return idx >= 0 ? _Match(start: idx, length: query.length) : null;
  }

  static ({String snippet, int adjusted}) _snippet(
    String text,
    int start,
    int length,
  ) {
    const ctx = 20;
    final s = (start - ctx).clamp(0, text.length);
    final e = (start + length + ctx).clamp(0, text.length);
    String snip = text.substring(s, e);
    if (s > 0) snip = '...$snip';
    if (e < text.length) snip = '$snip...';
    return (snippet: snip, adjusted: s > 0 ? (start - s) + 3 : (start - s));
  }

  static int _priority(String field) {
    if (field == 'Name' ||
        field.startsWith('Given') ||
        field.startsWith('Family')) {
      return 0;
    }
    if (field == 'Phone' || field == 'Email') {
      return 1;
    }
    return 2;
  }
}

class _Match {
  final int start;
  final int length;
  _Match({required this.start, required this.length});
}
