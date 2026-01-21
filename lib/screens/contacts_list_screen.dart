import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_contacts/models/contact/contact_properties.dart';
import 'contact_details_screen.dart';
import 'edit_contact_screen.dart';
import 'bulk_operations_screen.dart';
import 'blocked_numbers_screen.dart';
import 'groups_screen.dart';
import 'native_screen.dart';
import 'vcard_screen.dart';
import 'accounts_screen.dart';
import 'sim_contacts_screen.dart';
import 'me_card_screen.dart';
import '../utils/random_contact_generator.dart';
import '../utils/contact_search.dart';
import '../utils/list_helpers.dart';
import '../widgets/common/permission_error_screen.dart';
import '../widgets/common/empty_state.dart';
import '../widgets/common/account_picker_bottom_sheet.dart';
import '../widgets/common/refresh_progress_indicator.dart' as local;
import '../widgets/common/contact_list_item.dart';
import '../widgets/dialogs/count_dialog.dart';
import '../widgets/dialogs/delete_confirmation_dialog.dart';
import '../widgets/dialogs/operation_progress_dialog.dart';
import '../widgets/contacts/contacts_list_menu.dart';
import '../utils/ui_helpers.dart';

class ContactsListScreen extends StatefulWidget {
  final String? initialGroupFilter;
  const ContactsListScreen({super.key, this.initialGroupFilter});

  @override
  State<ContactsListScreen> createState() => _ContactsListScreenState();
}

class _ContactsListScreenState extends State<ContactsListScreen> {
  List<Contact> _contacts = [];
  Set<String> _selectedIds = {};
  bool _selectMode = false;
  bool _loading = true;
  bool _refreshing = false;
  String _query = '';
  String _searchMode = 'everything';
  List<Account> _accounts = [];
  Account? _selectedAccount;
  bool _loadingAccounts = true;
  List<Group> _groups = [];
  String? _selectedGroupId;
  bool _favoritesOnly = false;
  final _searchController = TextEditingController();
  PermissionStatus? _permissionStatus;
  StreamSubscription<List<ContactChange>>? _changeSub;
  StreamSubscription<List<ContactChange>>? _debugSub;

  @override
  void initState() {
    super.initState();
    if (widget.initialGroupFilter != null) {
      _selectedGroupId = widget.initialGroupFilter;
    }
    _checkPerms();
    if (kDebugMode) {
      _debugSub = FlutterContacts.onContactChange.listen((_) {});
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _changeSub?.cancel();
    _debugSub?.cancel();
    super.dispose();
  }

  void _setupListener() {
    if (_changeSub != null) return;
    _changeSub = FlutterContacts.onContactChange.listen((events) {
      if (!mounted || _loading) return;

      bool needsReload = false;
      for (final e in events) {
        if (e.type == ContactChangeType.removed) {
          setState(() {
            _contacts.removeWhere((c) => c.id == e.contactId);
            _selectedIds.remove(e.contactId);
          });
        } else if (e.type == ContactChangeType.added ||
            e.type == ContactChangeType.updated) {
          // For added/updated contacts, we need to reload to get the latest data
          needsReload = true;
        }
      }

      // Reload if there were added/updated contacts
      // Always reload when changes occur to ensure the list stays in sync
      if (needsReload) {
        _load(skipLoading: true);
      }
    });
  }

  Future<void> _loadAccounts() async {
    try {
      final accounts = await FlutterContacts.accounts.getAll();
      if (mounted) {
        setState(() {
          _accounts = accounts;
          _selectedAccount = null;
          _loadingAccounts = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingAccounts = false);
    }
  }

  Future<void> _loadGroups() async {
    try {
      final groups = await FlutterContacts.groups.getAll();
      bool reload = false;
      setState(() {
        _groups = groups;
        if (_selectedGroupId != null &&
            !groups.any((g) => g.id == _selectedGroupId)) {
          _selectedGroupId = null;
          _selectedAccount = null;
          reload = true;
        }
      });
      if (reload && mounted) await _load();
    } catch (_) {}
  }

  Future<void> _refreshAll() async {
    if (!mounted) return;
    setState(() {
      _refreshing = true;
      _loadingAccounts = true;
    });
    try {
      await _loadAccounts();
      await _loadGroups();
      await _load(skipLoading: true);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _checkPerms() async {
    setState(() {
      _loading = true;
      _permissionStatus = null;
    });
    try {
      final hasPerm = await FlutterContacts.permissions.has(
        PermissionType.readWrite,
      );
      if (!hasPerm) {
        final status = await FlutterContacts.permissions.request(
          PermissionType.readWrite,
        );
        if (status != PermissionStatus.granted &&
            status != PermissionStatus.limited) {
          if (mounted) setState(() => _permissionStatus = status);
          return;
        }
      }
      if (mounted) setState(() => _permissionStatus = PermissionStatus.granted);
      await _loadAccounts();
      await _loadGroups();
      await _load();
      if (mounted) _setupListener();
    } catch (_) {
      if (mounted) {
        try {
          final status = await FlutterContacts.permissions.check(
            PermissionType.readWrite,
          );
          setState(() => _permissionStatus = status);
        } catch (_) {
          setState(() => _permissionStatus = PermissionStatus.denied);
        }
        setState(() => _loading = false);
      }
    }
  }

  ContactFilter? _buildFilter() {
    // Group filter takes priority
    if (_selectedGroupId != null) {
      return ContactFilter.group(_selectedGroupId!);
    }
    // For name/phone/email modes, use native filtering when there's a query
    final trimmedQuery = _query.trim();
    if (trimmedQuery.isNotEmpty) {
      switch (_searchMode) {
        case 'name':
          return ContactFilter.name(trimmedQuery);
        case 'phone':
          return ContactFilter.phone(trimmedQuery);
        case 'email':
          return ContactFilter.email(trimmedQuery);
        default:
          // For "everything" mode, don't use native filter (filter client-side)
          return null;
      }
    }
    return null;
  }

  Future<void> _load({bool skipLoading = false}) async {
    // Load with appropriate properties for the current mode/query.
    if (!skipLoading) {
      setState(() => _loading = true);
    } else {
      setState(() => _refreshing = true);
    }
    try {
      final contacts = await FlutterContacts.getAll(
        properties: getProps(_searchMode, query: _query),
        filter: _buildFilter(),
        account: _selectedAccount,
      );
      if (mounted) {
        setState(() {
          _contacts = contacts;
          _loading = false;
          _refreshing = false;
          _cleanupSelection();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _refreshing = false;
        });
        UIHelpers.showError(context, e);
      }
    }
  }

  void _cleanupSelection() {
    if (!_selectMode || _selectedIds.isEmpty) return;
    final validIds = _filtered.map((c) => c.id).whereType<String>().toSet();
    _selectedIds.removeWhere((id) => !validIds.contains(id));
    if (_selectedIds.isEmpty) _selectMode = false;
  }

  void _toggleSelect() => setState(() {
    _selectMode = !_selectMode;
    if (!_selectMode) _selectedIds.clear();
  });

  void _toggleId(String id) => setState(() {
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
    } else {
      _selectedIds.add(id);
    }
    if (_selectedIds.isEmpty) _selectMode = false;
  });

  void _selectAll() => setState(() {
    _selectedIds = _filtered.map((c) => c.id).whereType<String>().toSet();
  });

  void _unselectAll() => setState(() {
    _selectedIds.clear();
    _selectMode = false;
  });

  bool get _allSelected {
    final ids = _filtered.map((c) => c.id).whereType<String>().toSet();
    return ids.isNotEmpty &&
        _selectedIds.length == ids.length &&
        _selectedIds.containsAll(ids);
  }

  Future<void> _deleteSelected() async {
    if (_selectedIds.isEmpty) return;
    final confirmed = await showDeleteConfirmationDialog(
      context,
      title: 'Delete Contacts',
      message: 'Delete ${_selectedIds.length} contact(s)?',
    );
    if (confirmed != true) return;
    try {
      final ids = _selectedIds.where((id) => id.isNotEmpty).toList();
      if (ids.isEmpty) return;
      await FlutterContacts.deleteAll(ids);
      if (mounted) {
        setState(() {
          _selectedIds.clear();
          _selectMode = false;
        });
        await _load();
      }
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, e);
      }
    }
  }

  Future<void> _deleteAll() async {
    final confirmed = await showDeleteAllConfirmationDialog(context);
    if (confirmed != true || !mounted) return;
    try {
      final ids = _contacts.map((c) => c.id).whereType<String>().toList();
      if (ids.isEmpty) return;
      await showOperationProgressDialog(
        context: context,
        message: 'Deleting contacts...',
        operation: FlutterContacts.deleteAll(ids),
      );
      if (mounted) await _load();
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, e);
      }
    }
  }

  Future<void> _bulkOps() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (c) =>
            BulkOperationsScreen(selectedContactIds: _selectedIds.toList()),
      ),
    );
    if (result == true && mounted) {
      setState(() {
        _selectedIds.clear();
        _selectMode = false;
      });
      await _load();
    }
  }

  Future<void> _create() async {
    final id = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const EditContactScreen()),
    );
    if (id != null && mounted) {
      final properties = Platform.isAndroid
          ? {...ContactProperties.all, ContactProperty.debugData}
          : ContactProperties.all;
      final contact = await FlutterContacts.get(
        id,
        properties: properties,
        account: _selectedAccount,
      );
      if (contact != null && mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ContactDetailsScreen(contact: contact),
          ),
        );
        await _load(skipLoading: true);
      } else if (mounted) {
        await _load();
      }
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
        selectedGroupId: _selectedGroupId,
        groups: _groups,
        onAccountSelected: (account) {
          setState(() {
            _selectedAccount = account;
            _selectedGroupId = null;
            _cleanupSelection();
          });
          _load(skipLoading: true);
        },
        onGroupSelected: (groupId) {
          setState(() {
            _selectedGroupId = groupId;
            _selectedAccount = null;
            _cleanupSelection();
          });
          _load();
        },
        onAllSelected: () {
          setState(() {
            _selectedAccount = null;
            _selectedGroupId = null;
            _cleanupSelection();
          });
          _load(skipLoading: true);
        },
      ),
    );
  }

  Future<void> _openDetails(Contact c) async {
    if (c.id == null) {
      await _load();
      return;
    }
    final properties = Platform.isAndroid
        ? {...ContactProperties.all, ContactProperty.debugData}
        : ContactProperties.all;
    final contact = await FlutterContacts.get(c.id!, properties: properties);
    if (contact == null) {
      if (mounted) await _load();
      return;
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ContactDetailsScreen(contact: contact)),
    );
    if (mounted) await _load(skipLoading: true);
  }

  Future<void> _showMe() async {
    try {
      final properties = Platform.isAndroid
          ? {...ContactProperties.all, ContactProperty.debugData}
          : ContactProperties.all;
      final profileContact = await FlutterContacts.profile.get(
        properties: properties,
      );
      if (!mounted) return;
      if (profileContact == null) {
        UIHelpers.showInfo(context, 'No Me card set');
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MeCardScreen(contact: profileContact),
        ),
      );
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, e);
      }
    }
  }

  Future<void> _createRandom() async {
    if (!mounted) return;
    final count = await showCountDialog(context);
    if (!mounted || count == null || count <= 0) return;
    try {
      await showOperationProgressDialog(
        context: context,
        message: 'Creating contacts...',
        operation: FlutterContacts.createAll(
          generateRandomContacts(count),
          account: _selectedAccount,
        ),
      );
      if (mounted) await _load();
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, e);
      }
    }
  }

  List<Contact> get _filtered =>
      filterContacts(_contacts, _query.trim(), _searchMode, _favoritesOnly);

  List<ContactSearchResult>? get _searchResults =>
      getSearchResults(_contacts, _query.trim(), _searchMode, _favoritesOnly);

  IconData get _searchIcon {
    switch (_searchMode) {
      case 'name':
        return MdiIcons.cardAccountDetails;
      case 'phone':
        return MdiIcons.cardAccountPhone;
      case 'email':
        return MdiIcons.cardAccountMail;
      default:
        return Icons.search;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _permissionStatus == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Contacts')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_permissionStatus != null &&
        _permissionStatus != PermissionStatus.granted &&
        _permissionStatus != PermissionStatus.limited) {
      return Scaffold(
        appBar: AppBar(title: const Text('Contacts')),
        body: PermissionErrorScreen(
          permissionStatus: _permissionStatus!,
          onRetry: _checkPerms,
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectMode ? '${_selectedIds.length} selected' : 'Contacts',
        ),
        bottom: !_loadingAccounts && !_selectMode
            ? PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    local.RefreshProgressIndicator(isRefreshing: _refreshing),
                    Container(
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
                                  _selectedGroupId != null
                                      ? Icons.group_outlined
                                      : _selectedAccount == null
                                      ? Icons.all_inclusive
                                      : Icons.account_circle_outlined,
                                  color: Colors.grey.shade400,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _selectedGroupId != null
                                        ? _groups
                                              .firstWhere(
                                                (g) => g.id == _selectedGroupId,
                                                orElse: () => Group(name: ''),
                                              )
                                              .name
                                        : _selectedAccount == null
                                        ? 'All Contacts'
                                        : _selectedAccount!.name,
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
                      ),
                    ),
                  ],
                ),
              )
            : PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: local.RefreshProgressIndicator(
                  isRefreshing: _refreshing,
                ),
              ),
        leading: _selectMode
            ? IconButton(icon: const Icon(Icons.close), onPressed: _unselectAll)
            : null,
        actions: [
          if (_selectMode) ...[
            if (!_allSelected)
              IconButton(
                icon: const Icon(Icons.select_all),
                onPressed: _selectAll,
              ),
            if (_selectedIds.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: _bulkOps,
              ),
            if (_selectedIds.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: _deleteSelected,
              ),
          ] else
            ContactsListMenu(
              onSelect: _toggleSelect,
              onRefresh: _refreshAll,
              onAccounts: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AccountsScreen()),
                );
              },
              onGroups: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const GroupsScreen()),
                );
              },
              onBlockedNumbers: () {
                if (Platform.isAndroid) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const BlockedNumbersScreen(),
                    ),
                  );
                }
              },
              onSimContacts: () {
                if (Platform.isAndroid) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SimContactsScreen(),
                    ),
                  );
                }
              },
              onMeCard: () {
                if (Platform.isMacOS || Platform.isAndroid) {
                  _showMe();
                }
              },
              onNative: () {
                if (Platform.isIOS || Platform.isAndroid) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NativeScreen()),
                  );
                }
              },
              onVCard: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const VCardScreen()),
                );
              },
              onDeleteAll: _deleteAll,
              onCreateRandom: _createRandom,
            ),
        ],
      ),
      body: Column(
        children: [
          if (!_loading && (_contacts.isNotEmpty || _query.isNotEmpty))
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText:
                            'Search ${_filtered.length} contact${_filtered.length == 1 ? '' : 's'}...',
                        prefixIcon: Icon(_searchIcon),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _query = '';
                                    _cleanupSelection();
                                  });
                                  // Reload contacts without filter when clearing search
                                  _load(skipLoading: true);
                                },
                              )
                            : null,
                      ),
                      autocorrect: false,
                      onChanged: (v) {
                        final previousTrimmed = _query.trim();
                        final nextTrimmed = v.trim();
                        setState(() {
                          _query = v;
                          _cleanupSelection();
                        });
                        // For name/phone/email modes, reload with native filtering when query changes
                        // For "everything" mode, reload only when transitioning between empty/non-empty
                        if (_searchMode == 'everything') {
                          if (previousTrimmed.isEmpty != nextTrimmed.isEmpty) {
                            _load(skipLoading: true);
                          }
                        } else {
                          _load(skipLoading: true);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    initialValue: _searchMode,
                    icon: const Icon(Icons.tune),
                    onSelected: (v) {
                      setState(() {
                        _searchMode = v;
                        _cleanupSelection();
                      });
                      // Reload contacts with appropriate properties for the new search mode
                      _load(skipLoading: true);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'everything',
                        child: Text('Search Everything'),
                      ),
                      PopupMenuItem(value: 'name', child: Text('Search Name')),
                      PopupMenuItem(
                        value: 'phone',
                        child: Text('Search Phone'),
                      ),
                      PopupMenuItem(
                        value: 'email',
                        child: Text('Search Email'),
                      ),
                    ],
                  ),
                  if (Platform.isAndroid) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      icon: Icon(
                        _favoritesOnly ? Icons.star : Icons.star_border,
                        color: _favoritesOnly ? Colors.amber : null,
                      ),
                      onPressed: () {
                        setState(() {
                          _favoritesOnly = !_favoritesOnly;
                          _cleanupSelection();
                        });
                      },
                      tooltip: _favoritesOnly
                          ? 'Show all contacts'
                          : 'Show favorites only',
                    ),
                  ],
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? EmptyState(
                    icon: Icons.contacts_outlined,
                    message: _query.isEmpty
                        ? 'No contacts found'
                        : 'No contacts match your search',
                  )
                : ListView.builder(
                    itemCount: _filtered.length,
                    itemBuilder: (_, i) {
                      final contact = _filtered[i];
                      final id = contact.id;
                      if (id == null) return const SizedBox.shrink();
                      final selected = _selectedIds.contains(id);
                      final result = _searchResults?.firstWhere(
                        (r) => r.contact.id == id,
                        orElse: () =>
                            ContactSearchResult(contact: contact, snippets: []),
                      );
                      return ContactListItem(
                        contact: contact,
                        selected: selected,
                        selectMode: _selectMode,
                        snippets: result?.snippets ?? [],
                        onTap: () =>
                            _selectMode ? _toggleId(id) : _openDetails(contact),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: _selectMode
          ? null
          : FloatingActionButton(
              onPressed: _create,
              child: const Icon(Icons.add),
            ),
    );
  }
}
