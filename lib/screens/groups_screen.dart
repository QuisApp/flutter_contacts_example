import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../widgets/common/account_picker_bottom_sheet.dart';
import '../utils/ui_helpers.dart';
import 'contacts_list_screen.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  List<Group> _groups = [];
  bool _loading = true;
  String? _error;
  List<Account> _accounts = [];
  Account? _selectedAccount;
  bool _loadingAccounts = true;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
    _loadGroups();
  }

  Future<void> _loadAccounts() async {
    try {
      final accounts = await FlutterContacts.accounts.getAll();
      setState(() {
        _accounts = accounts;
        _selectedAccount = null;
        _loadingAccounts = false;
      });
    } catch (e) {
      setState(() => _loadingAccounts = false);
    }
  }

  Future<void> _loadGroups() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final groups = await FlutterContacts.groups.getAll(
        accounts: _selectedAccount != null ? [_selectedAccount!] : null,
        withContactCount: true,
      );
      setState(() {
        _groups = groups;
        _loading = false;
      });
    } catch (e) {
      Log.error('Error loading groups: $e');
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _showAccountPicker() async {
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey.shade900,
      builder: (context) => AccountPickerBottomSheet(
        accounts: _accounts,
        selectedAccount: _selectedAccount,
        onAccountSelected: (account) {
          setState(() => _selectedAccount = account);
          _loadGroups();
        },
        onAllSelected: () {
          setState(() => _selectedAccount = null);
          _loadGroups();
        },
      ),
    );
  }

  Future<void> _delete(Group g) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Group'),
        content: Text(
          'Are you sure you want to delete "${g.name}"? This will not delete the contacts in the group.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && g.id != null) {
      try {
        await FlutterContacts.groups.delete(g.id!);
        _loadGroups();
      } catch (e) {
        if (mounted) {
          UIHelpers.showError(context, 'Failed to delete group: $e');
        }
      }
    }
  }

  Future<void> _rename(Group g) async {
    final c = TextEditingController(text: g.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Group'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Group Name'),
          textCapitalization: TextCapitalization.words,
          autocorrect: false,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, c.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty && name != g.name) {
      try {
        await FlutterContacts.groups.update(
          Group(id: g.id, name: name, account: g.account),
        );
        _loadGroups();
      } catch (e) {
        if (mounted) {
          UIHelpers.showError(context, 'Failed to rename group: $e');
        }
      }
    }
  }

  void _view(Group g) {
    if (g.id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ContactsListScreen(initialGroupFilter: g.id!),
      ),
    );
  }

  String _countText(Group g) {
    final count = g.contactCount ?? 0;
    return '$count contact${count == 1 ? '' : 's'}';
  }

  Future<void> _create() async {
    final c = TextEditingController();
    Account? account;
    bool valid = false;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Create Group'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: c,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Group Name',
                      hintText: 'Enter group name',
                    ),
                    textCapitalization: TextCapitalization.words,
                    autocorrect: false,
                    onChanged: (v) =>
                        setState(() => valid = v.trim().isNotEmpty),
                  ),
                  if (!_loadingAccounts && _accounts.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Account',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<Account?>(
                      initialValue: account,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      hint: const Text('Default Account'),
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem<Account?>(
                          value: null,
                          child: Row(
                            children: [
                              Icon(
                                Icons.account_circle_outlined,
                                color: Colors.grey,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text('Default Account'),
                            ],
                          ),
                        ),
                        ..._accounts.map(
                          (a) => DropdownMenuItem<Account?>(
                            value: a,
                            child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Icon(
                                    Icons.account_circle_outlined,
                                    color: Colors.grey.shade600,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          a.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w500,
                                            fontSize: 13,
                                            height: 1.1,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          a.type,
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 10,
                                            height: 1.0,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => account = v),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: valid
                  ? () => Navigator.pop(ctx, {
                      'name': c.text.trim(),
                      'account': account,
                    })
                  : null,
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (result != null &&
        result['name'] != null &&
        result['name'].toString().isNotEmpty) {
      try {
        await FlutterContacts.groups.create(
          result['name'] as String,
          account: result['account'] as Account?,
        );
        _loadGroups();
      } catch (e) {
        if (mounted) {
          UIHelpers.showError(context, 'Failed to create group: $e');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Groups'),
      actions: [
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: _create,
          tooltip: 'Create Group',
        ),
      ],
      bottom: !_loadingAccounts
          ? PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade800,
                  border: Border(
                    bottom: BorderSide(
                      color: Colors.grey.shade700.withValues(alpha: 0.5),
                      width: 1,
                    ),
                  ),
                ),
                child: InkWell(
                  onTap: _showAccountPicker,
                  child: SizedBox(
                    height: 48,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Icon(
                            _selectedAccount == null
                                ? Icons.all_inclusive
                                : Icons.account_circle_outlined,
                            color: Colors.grey.shade400,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _selectedAccount == null
                                  ? 'All Accounts'
                                  : _selectedAccount!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: Colors.grey.shade300,
                                fontSize: 14,
                                letterSpacing: 0.2,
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
                ),
              ),
            )
          : null,
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Error: $_error'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _loadGroups,
                  child: const Text('Retry'),
                ),
              ],
            ),
          )
        : _groups.isEmpty
        ? const Center(child: Text('No groups found'))
        : RefreshIndicator(
            onRefresh: _loadGroups,
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: _groups.length,
              itemBuilder: (_, i) {
                final g = _groups[i];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    vertical: 4,
                    horizontal: 8,
                  ),
                  child: InkWell(
                    onTap: () => _view(g),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  g.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _countText(g),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (_selectedAccount == null &&
                                    g.account != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    g.account!.name,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          PopupMenuButton(
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                child: const Text('View Contacts'),
                                onTap: () => _view(g),
                              ),
                              if (g.id != null) ...[
                                PopupMenuItem(
                                  child: const Text('Rename'),
                                  onTap: () => _rename(g),
                                ),
                                PopupMenuItem(
                                  child: const Text('Delete'),
                                  onTap: () => _delete(g),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
  );
}
