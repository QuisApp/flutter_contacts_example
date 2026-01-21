import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/accounts/account.dart';
import 'package:flutter_contacts/models/groups/group.dart';

class AccountPickerBottomSheet extends StatelessWidget {
  final List<Account> accounts;
  final Account? selectedAccount;
  final String? selectedGroupId;
  final List<Group> groups;
  final ValueChanged<Account?>? onAccountSelected;
  final ValueChanged<String?>? onGroupSelected;
  final VoidCallback? onAllSelected;
  final bool showAllOption;

  const AccountPickerBottomSheet({
    super.key,
    required this.accounts,
    this.selectedAccount,
    this.selectedGroupId,
    this.groups = const [],
    this.onAccountSelected,
    this.onGroupSelected,
    this.onAllSelected,
    this.showAllOption = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showAllOption) _buildAllContactsOption(context),
              _buildAccountsSection(context),
              if (groups.isNotEmpty) _buildGroupsSection(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAllContactsOption(BuildContext context) {
    final isSelected = selectedAccount == null && selectedGroupId == null;
    return ListTile(
      leading: Icon(
        Icons.all_inclusive,
        color: isSelected ? Colors.blue.shade400 : Colors.grey.shade400,
      ),
      title: Text(
        'All Contacts',
        style: TextStyle(
          color: isSelected ? Colors.blue.shade400 : Colors.grey.shade300,
        ),
      ),
      trailing: isSelected
          ? Icon(Icons.check, color: Colors.blue.shade400)
          : null,
      onTap: () {
        Navigator.pop(context);
        onAllSelected?.call();
      },
    );
  }

  Widget _buildAccountsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            'Accounts',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade500,
              fontSize: 12,
            ),
          ),
        ),
        if (accounts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'No accounts found',
              style: TextStyle(color: Colors.grey.shade500),
            ),
          )
        else
          ...accounts.map((account) => _buildAccountTile(context, account)),
      ],
    );
  }

  Widget _buildAccountTile(BuildContext context, Account account) {
    final isSelected =
        selectedAccount != null &&
        selectedAccount!.name == account.name &&
        selectedAccount!.type == account.type;
    return ListTile(
      leading: Icon(
        Icons.account_circle_outlined,
        color: isSelected ? Colors.blue.shade400 : Colors.grey.shade400,
      ),
      title: Text(
        account.name,
        style: TextStyle(
          color: isSelected ? Colors.blue.shade400 : Colors.grey.shade300,
        ),
      ),
      subtitle: account.type.isNotEmpty
          ? Text(
              account.type,
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            )
          : null,
      trailing: isSelected
          ? Icon(Icons.check, color: Colors.blue.shade400)
          : null,
      onTap: () {
        Navigator.pop(context);
        onAccountSelected?.call(account);
      },
    );
  }

  Widget _buildGroupsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            'Groups',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade500,
              fontSize: 12,
            ),
          ),
        ),
        ...groups.map((group) => _buildGroupTile(context, group)),
      ],
    );
  }

  Widget _buildGroupTile(BuildContext context, Group group) {
    final isSelected = selectedGroupId == group.id;
    return ListTile(
      leading: Icon(
        Icons.group_outlined,
        color: isSelected ? Colors.blue.shade400 : Colors.grey.shade400,
      ),
      title: Text(
        group.name,
        style: TextStyle(
          color: isSelected ? Colors.blue.shade400 : Colors.grey.shade300,
        ),
      ),
      subtitle: Text(
        group.account?.name ?? 'Local',
        style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
      ),
      trailing: isSelected
          ? Icon(Icons.check, color: Colors.blue.shade400)
          : null,
      onTap: () {
        Navigator.pop(context);
        onGroupSelected?.call(group.id);
      },
    );
  }
}
