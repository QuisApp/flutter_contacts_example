import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/properties/phone.dart';
import 'package:flutter_contacts/models/properties/email.dart';
import 'package:flutter_contacts/models/labels/label.dart';

String getLabelText<T extends Enum>(Label<T> label) {
  return label.customLabel ?? label.label.name;
}

Widget buildPhoneItem({
  required int index,
  required Phone phone,
  required bool canBlock,
  required bool loadingBlocked,
  required bool Function(String) isBlocked,
  required void Function(String) onToggleBlock,
  required Future<void> Function(int, Phone) onEdit,
  required void Function(int) onDelete,
  required void Function(int) onTogglePrimary,
}) {
  final label = getLabelText(phone.label);
  final isPrimary = phone.isPrimary == true;
  final blocked = canBlock && isBlocked(phone.number);

  return Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      title: Text(phone.number),
      subtitle: Text(
        [
          label,
          if (isPrimary && Platform.isAndroid) 'Primary',
          if (blocked) 'Blocked',
        ].where((s) => s.isNotEmpty).join(' • '),
        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (Platform.isAndroid && canBlock)
            IconButton(
              icon: Icon(
                isBlocked(phone.number) ? Icons.block : Icons.block_outlined,
                size: 20,
                color: isBlocked(phone.number)
                    ? Colors.red.shade400
                    : Colors.grey.shade600,
              ),
              onPressed: loadingBlocked
                  ? null
                  : () => onToggleBlock(phone.number),
              tooltip: isBlocked(phone.number) ? 'Unblock' : 'Block',
            ),
          if (Platform.isAndroid)
            IconButton(
              icon: Icon(
                isPrimary ? Icons.star : Icons.star_outline,
                size: 20,
                color: Colors.grey.shade600,
              ),
              onPressed: () => onTogglePrimary(index),
              tooltip: isPrimary ? 'Unset Primary' : 'Set as Primary',
            ),
          IconButton(
            icon: Icon(Icons.edit, size: 20, color: Colors.grey.shade600),
            onPressed: () => onEdit(index, phone),
            tooltip: 'Edit',
          ),
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              size: 20,
              color: Colors.grey.shade600,
            ),
            onPressed: () => onDelete(index),
            tooltip: 'Delete',
            style: IconButton.styleFrom(foregroundColor: Colors.red.shade400),
          ),
        ],
      ),
    ),
  );
}

Widget buildEmailItem({
  required int index,
  required Email email,
  required Future<void> Function(int, Email) onEdit,
  required void Function(int) onDelete,
  required void Function(int) onTogglePrimary,
}) {
  final label = getLabelText(email.label);
  final isPrimary = email.isPrimary == true;

  return Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      title: Text(email.address),
      subtitle: Text(
        isPrimary && Platform.isAndroid ? '$label • Primary' : label,
        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (Platform.isAndroid)
            IconButton(
              icon: Icon(
                isPrimary ? Icons.star : Icons.star_outline,
                size: 20,
                color: Colors.grey.shade600,
              ),
              onPressed: () => onTogglePrimary(index),
              tooltip: isPrimary ? 'Unset Primary' : 'Set as Primary',
            ),
          IconButton(
            icon: Icon(Icons.edit, size: 20, color: Colors.grey.shade600),
            onPressed: () => onEdit(index, email),
            tooltip: 'Edit',
          ),
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              size: 20,
              color: Colors.grey.shade600,
            ),
            onPressed: () => onDelete(index),
            tooltip: 'Delete',
            style: IconButton.styleFrom(foregroundColor: Colors.red.shade400),
          ),
        ],
      ),
    ),
  );
}
