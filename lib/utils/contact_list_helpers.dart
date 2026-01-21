import 'package:flutter_contacts/models/properties/phone.dart';
import 'package:flutter_contacts/models/properties/email.dart';

class ContactListHelpers {
  static List<T> togglePrimary<T>({
    required List<T> items,
    required int index,
    required T Function(T, bool) updateItem,
  }) {
    final item = items[index];
    final isPrimary = _isPrimary(item);

    return items
        .asMap()
        .entries
        .map(
          (e) => e.key == index
              ? updateItem(e.value, !isPrimary)
              : _clearPrimary(e.value),
        )
        .toList();
  }

  static bool _isPrimary<T>(T item) {
    if (item is Phone) return item.isPrimary == true;
    if (item is Email) return item.isPrimary == true;
    return false;
  }

  static T _clearPrimary<T>(T item) {
    if (item is Phone) return item.copyWith(isPrimary: null) as T;
    if (item is Email) return item.copyWith(isPrimary: null) as T;
    return item;
  }
}
