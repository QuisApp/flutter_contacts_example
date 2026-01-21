import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';

typedef ContactChangeHandler =
    void Function(ContactChange event, BuildContext context);

class ContactChangeListener {
  StreamSubscription<List<ContactChange>>? _subscription;
  final String? contactId;
  final Map<ContactChangeType, ContactChangeHandler> handlers;

  ContactChangeListener({required this.contactId, required this.handlers});

  void start(BuildContext context) {
    _subscription = FlutterContacts.onContactChange.listen((events) {
      for (final event in events) {
        if (contactId != null && event.contactId != contactId) {
          continue;
        }

        if (!context.mounted) return;

        final handler = handlers[event.type];
        if (handler != null) {
          handler(event, context);
        }
      }
    });
  }

  void stop() {
    _subscription?.cancel();
    _subscription = null;
  }

  void dispose() {
    stop();
  }
}
