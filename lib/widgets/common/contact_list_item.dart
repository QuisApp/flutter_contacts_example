import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:flutter_contacts/models/contact/contact.dart';
import '../../utils/contact_search.dart';
import 'contact_avatar.dart';

class ContactListItem extends StatelessWidget {
  final Contact contact;
  final bool selected;
  final bool selectMode;
  final List<SearchSnippet> snippets;
  final VoidCallback onTap;

  const ContactListItem({
    super.key,
    required this.contact,
    required this.selected,
    required this.selectMode,
    this.snippets = const [],
    required this.onTap,
  });

  bool _isNameField(String field) {
    return field == 'Name' ||
        field.startsWith('Given') ||
        field.startsWith('Family') ||
        field.startsWith('Middle') ||
        field == 'Prefix' ||
        field == 'Suffix' ||
        field == 'Nickname';
  }

  IconData? _getFieldIcon(String field) {
    if (field == 'Phone') {
      return MdiIcons.phone;
    } else if (field == 'Email') {
      return MdiIcons.email;
    } else if (field.startsWith('Address')) {
      return MdiIcons.mapMarker;
    } else if (field.startsWith('Organization')) {
      return MdiIcons.briefcase;
    } else if (field == 'Website') {
      return MdiIcons.web;
    } else if (field == 'Social Media') {
      return MdiIcons.shareVariant;
    } else if (field == 'Event') {
      return MdiIcons.calendar;
    } else if (field == 'Relation') {
      return MdiIcons.accountGroup;
    } else if (field == 'Note') {
      return MdiIcons.noteText;
    } else if (_isNameField(field)) {
      // Name fields (Given Name, Family Name, Nickname, etc.)
      return MdiIcons.account;
    }
    return null;
  }

  int? _findMatchIndexInDisplayName(SearchSnippet nameSnippet) {
    if (contact.displayName == null) return null;

    final name = contact.displayName!;
    final text = nameSnippet.text;
    final start = nameSnippet.matchStart.clamp(0, text.length);
    final end = (nameSnippet.matchStart + nameSnippet.matchLength).clamp(
      0,
      text.length,
    );
    final match = text.substring(start, end);
    var idx = name.toLowerCase().indexOf(match.toLowerCase());

    // If not found in display name, check name constituents
    // (e.g., match might be in nickname but not in display name)
    if (idx < 0 && contact.name != null) {
      final n = contact.name!;
      final nameComponents = [
        n.first,
        n.last,
        n.middle,
        n.nickname,
        n.prefix,
        n.suffix,
      ].whereType<String>().toList();

      for (final component in nameComponents) {
        if (component.toLowerCase().contains(match.toLowerCase())) {
          final componentInDisplay = name.toLowerCase().indexOf(
            component.toLowerCase(),
          );
          if (componentInDisplay >= 0) {
            final matchInComponent = component.toLowerCase().indexOf(
              match.toLowerCase(),
            );
            if (matchInComponent >= 0) {
              idx = componentInDisplay + matchInComponent;
              break;
            }
          }
          idx = name.toLowerCase().indexOf(match.toLowerCase());
          if (idx >= 0) break;
        }
      }
    }

    return idx >= 0 ? idx : null;
  }

  Widget _buildTitle() {
    final nameSnippet =
        snippets.isNotEmpty && _isNameField(snippets.first.field)
        ? snippets.first
        : null;

    if (nameSnippet != null && contact.displayName != null) {
      final idx = _findMatchIndexInDisplayName(nameSnippet);
      if (idx != null) {
        final text = nameSnippet.text;
        final start = nameSnippet.matchStart.clamp(0, text.length);
        final end = (nameSnippet.matchStart + nameSnippet.matchLength).clamp(
          0,
          text.length,
        );
        final match = text.substring(start, end);

        return _HighlightedText(
          text: contact.displayName!,
          highlightStart: idx,
          highlightLength: match.length,
          style: TextStyle(
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            color: selected ? Colors.blue.shade400 : Colors.white,
            fontSize: 16,
          ),
        );
      }
    }

    return Text(
      contact.displayName ?? 'Unnamed',
      style: TextStyle(
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        color: selected ? Colors.blue.shade400 : Colors.white,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget? _buildSubtitle() {
    if (snippets.isEmpty) return null;
    final snippet = snippets.first;

    // For name fields, only show in subtitle if we couldn't highlight in title
    if (_isNameField(snippet.field)) {
      if (_findMatchIndexInDisplayName(snippet) != null) {
        // Name match is highlighted in title, don't show in subtitle
        return null;
      }
      // Name match not in display name, show as snippet
    }

    final icon = _getFieldIcon(snippet.field);

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: Colors.grey.shade500),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: _HighlightedText(
              text: snippet.text,
              highlightStart: snippet.matchStart,
              highlightLength: snippet.matchLength,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: selectMode
          ? Checkbox(value: selected, onChanged: (_) => onTap())
          : ContactAvatar(
              displayName: contact.displayName,
              thumbnail: contact.photo?.thumbnail,
              radius: 24,
            ),
      title: _buildTitle(),
      subtitle: _buildSubtitle(),
      onTap: onTap,
      selected: selected,
    );
  }
}

class _HighlightedText extends StatelessWidget {
  final String text;
  final int highlightStart;
  final int highlightLength;
  final TextStyle style;

  const _HighlightedText({
    required this.text,
    required this.highlightStart,
    required this.highlightLength,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    if (highlightStart < 0 ||
        highlightStart >= text.length ||
        highlightLength <= 0) {
      return Text(
        text,
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    final end = (highlightStart + highlightLength).clamp(0, text.length);
    return RichText(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: style,
        children: [
          TextSpan(text: text.substring(0, highlightStart)),
          TextSpan(
            text: text.substring(highlightStart, end),
            style: style.copyWith(
              backgroundColor: Colors.yellow.withValues(alpha: 0.3),
              fontWeight: FontWeight.bold,
            ),
          ),
          TextSpan(text: text.substring(end)),
        ],
      ),
    );
  }
}
