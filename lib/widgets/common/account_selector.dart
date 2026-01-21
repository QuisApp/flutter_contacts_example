import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/accounts/account.dart';
import 'account_picker_bottom_sheet.dart';

class AccountSelector extends StatelessWidget {
  final List<Account> accounts;
  final Account? selectedAccount;
  final Account? defaultAccount;
  final ValueChanged<Account?>? onChanged;
  final bool showAllOption;

  const AccountSelector({
    super.key,
    required this.accounts,
    this.selectedAccount,
    this.defaultAccount,
    this.onChanged,
    this.showAllOption = false,
  });

  @override
  Widget build(BuildContext context) {
    if (accounts.isEmpty) {
      return const SizedBox.shrink();
    }

    return InkWell(
      onTap: () => _showAccountPicker(context),
      child: SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(
                selectedAccount == null
                    ? Icons.all_inclusive
                    : (defaultAccount != null &&
                              selectedAccount!.name == defaultAccount!.name &&
                              selectedAccount!.type == defaultAccount!.type
                          ? Icons.account_circle
                          : Icons.account_circle_outlined),
                color: Colors.grey.shade400,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  selectedAccount == null
                      ? (showAllOption ? 'All Accounts' : 'Select Account')
                      : selectedAccount!.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade300,
                    fontSize: 14,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_drop_down,
                color: Colors.grey.shade400,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAccountPicker(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey.shade900,
      builder: (context) => AccountPickerBottomSheet(
        accounts: accounts,
        selectedAccount: selectedAccount,
        showAllOption: showAllOption,
        onAccountSelected: (account) {
          onChanged?.call(account);
        },
        onAllSelected: showAllOption
            ? () {
                onChanged?.call(null);
              }
            : null,
      ),
    );
  }
}
