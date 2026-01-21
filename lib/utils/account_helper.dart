import 'package:flutter_contacts/flutter_contacts.dart';

class AccountHelper {
  static Future<AccountData> loadAccounts({bool selectDefault = true}) async {
    try {
      final accounts = await FlutterContacts.accounts.getAll();
      final defaultAccount = await FlutterContacts.accounts.getDefault();

      Account? selectedAccount;
      if (selectDefault) {
        if (defaultAccount != null && accounts.isNotEmpty) {
          try {
            selectedAccount = accounts.firstWhere(
              (account) =>
                  account.name == defaultAccount.name &&
                  account.type == defaultAccount.type,
            );
          } catch (e) {
            selectedAccount = accounts.isNotEmpty ? accounts.first : null;
          }
        } else if (accounts.isNotEmpty) {
          selectedAccount = accounts.first;
        }
      }

      return AccountData(
        accounts: accounts,
        defaultAccount: defaultAccount,
        selectedAccount: selectedAccount,
      );
    } catch (e) {
      return AccountData(
        accounts: [],
        defaultAccount: null,
        selectedAccount: null,
      );
    }
  }
}

class AccountData {
  final List<Account> accounts;
  final Account? defaultAccount;
  final Account? selectedAccount;

  AccountData({
    required this.accounts,
    this.defaultAccount,
    this.selectedAccount,
  });
}
