import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../utils/image_utils.dart';
import '../utils/account_helper.dart';
import '../widgets/common/editable_list_field.dart';
import '../widgets/common/expandable_section.dart';
import '../widgets/common/section_title.dart';
import '../widgets/common/account_selector.dart';
import '../widgets/dialogs/phone_dialog.dart';
import '../widgets/dialogs/email_dialog.dart';
import '../widgets/dialogs/address_dialog.dart';
import '../widgets/dialogs/website_dialog.dart';
import '../widgets/dialogs/social_media_dialog.dart';
import '../widgets/dialogs/event_dialog.dart';
import '../widgets/dialogs/relation_dialog.dart';
import '../widgets/edit_contact/phone_email_item_builder.dart' as item_builder;
import '../utils/contact_form_helpers.dart';
import '../utils/contact_modifiers.dart';
import '../utils/ui_helpers.dart';
import '../widgets/common/add_button.dart';

class EditContactScreen extends StatefulWidget {
  final Contact? contact;
  const EditContactScreen({super.key, this.contact});

  @override
  State<EditContactScreen> createState() => _EditContactScreenState();
}

class _EditContactScreenState extends State<EditContactScreen> {
  late Contact _contact;
  bool _isNew = false;
  Uint8List? _photoData;
  Uint8List? _displayPhoto;
  bool _processing = false;
  StreamSubscription<List<ContactChange>>? _sub;
  List<Account> _accounts = [];
  Account? _selectedAccount;
  Account? _defaultAccount;
  bool _loadingAccounts = true;
  final _nameControllers = <String, TextEditingController>{};
  final _orgControllers = <String, TextEditingController>{};
  final _noteController = TextEditingController();
  final _ringtoneController = TextEditingController();
  bool _favorite = false;
  bool _voicemail = false;
  String? _ringtoneTitle;
  final Set<String> _toBlock = {};
  final Set<String> _toUnblock = {};
  Map<String, bool> _initialBlocked = {};
  bool _loadingBlocked = false;
  bool _canBlock = false;
  bool _nameExpanded = false;
  bool _orgExpanded = false;
  List<Group> _allGroups = [];
  Set<String> _selectedGroupIds = {};
  Set<String> _initialGroupIds = {};
  bool _loadingGroups = false;

  @override
  void initState() {
    super.initState();
    _initControllers();
    if (widget.contact != null) {
      _contact = Contact(
        id: widget.contact!.id,
        displayName: widget.contact!.displayName,
        name: widget.contact!.name,
        phones: List.from(widget.contact!.phones),
        emails: List.from(widget.contact!.emails),
        addresses: List.from(widget.contact!.addresses),
        organizations: List.from(widget.contact!.organizations),
        websites: List.from(widget.contact!.websites),
        socialMedias: List.from(widget.contact!.socialMedias),
        events: List.from(widget.contact!.events),
        relations: List.from(widget.contact!.relations),
        notes: List.from(widget.contact!.notes),
        photo: widget.contact!.photo,
        android: widget.contact!.android,
        metadata: widget.contact!.metadata,
      );
      _loadData();
      _setupListener();
      _loadBlocked();
      _loadGroups();
    } else {
      _isNew = true;
      _contact = Contact(
        name: Name(),
        phones: [],
        emails: [],
        addresses: [],
        organizations: [],
        websites: [],
        socialMedias: [],
        events: [],
        relations: [],
        notes: [],
      );
      _loadAccounts();
    }
  }

  void _initControllers() {
    _nameControllers['prefix'] = TextEditingController();
    _nameControllers['given'] = TextEditingController();
    _nameControllers['middle'] = TextEditingController();
    _nameControllers['family'] = TextEditingController();
    _nameControllers['suffix'] = TextEditingController();
    _nameControllers['nickname'] = TextEditingController();
    _nameControllers['previous'] = TextEditingController();
    _nameControllers['phoneticGiven'] = TextEditingController();
    _nameControllers['phoneticMiddle'] = TextEditingController();
    _nameControllers['phoneticFamily'] = TextEditingController();
    _orgControllers['company'] = TextEditingController();
    _orgControllers['title'] = TextEditingController();
    _orgControllers['department'] = TextEditingController();
    _orgControllers['phonetic'] = TextEditingController();
    _orgControllers['jobDesc'] = TextEditingController();
    _orgControllers['symbol'] = TextEditingController();
    _orgControllers['office'] = TextEditingController();
  }

  @override
  void dispose() {
    _sub?.cancel();
    for (final c in _nameControllers.values) {
      c.dispose();
    }
    for (final c in _orgControllers.values) {
      c.dispose();
    }
    _noteController.dispose();
    _ringtoneController.dispose();
    super.dispose();
  }

  void _setupListener() {
    if (_isNew || _contact.id == null) return;
    _sub = FlutterContacts.onContactChange.listen((events) {
      for (final e in events) {
        if (e.contactId != _contact.id || !mounted) continue;
        switch (e.type) {
          case ContactChangeType.removed:
            final root = Navigator.of(context, rootNavigator: true);
            final reg = Navigator.of(context, rootNavigator: false);
            while (root.canPop()) {
              root.pop();
            }
            reg.popUntil((r) => r.isFirst);
            break;
          case ContactChangeType.updated:
          case ContactChangeType.added:
            _handleUpdated();
            break;
        }
      }
    });
  }

  Future<void> _handleUpdated() async {
    if (!mounted || _contact.id == null) return;
    // Check if this route is still active - if not, we've already popped manually
    final route = ModalRoute.of(context);
    final isRouteActive = route?.isCurrent == true && route?.isActive == true;
    if (!isRouteActive) {
      // Already popped manually, skip listener-triggered pop
      return;
    }
    // Just pop back - the details screen's listener will handle the refresh
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _loadAccounts() async {
    final data = await AccountHelper.loadAccounts(selectDefault: true);
    setState(() {
      _accounts = data.accounts;
      _defaultAccount = data.defaultAccount;
      _selectedAccount = data.selectedAccount;
      _loadingAccounts = false;
    });
    // Reload groups with the selected account for new contacts
    if (_isNew) {
      await _loadGroups();
    }
  }

  void _loadData() {
    ContactFormHelpers.populateNameControllers(_nameControllers, _contact.name);
    ContactFormHelpers.populateOrgControllers(
      _orgControllers,
      _contact.organizations,
    );
    if (_contact.notes.isNotEmpty) {
      _noteController.text = _contact.notes.first.note;
    }
    if (_contact.photo?.fullSize != null) {
      _photoData = _contact.photo!.fullSize;
      _displayPhoto = _contact.photo!.fullSize;
    }
    _favorite = _contact.android?.isFavorite ?? false;
    _voicemail = _contact.android?.sendToVoicemail ?? false;
    _ringtoneController.text = _contact.android?.customRingtone ?? '';
    if (_contact.android?.customRingtone != null) {
      _loadRingtoneTitle(_contact.android!.customRingtone!);
    }
    if (!_isNew) {
      if (ContactFormHelpers.shouldExpandNameSection(_nameControllers)) {
        _nameExpanded = true;
      }
      if (ContactFormHelpers.shouldExpandOrgSection(_orgControllers)) {
        _orgExpanded = true;
      }
    }
  }

  Future<void> _loadBlocked() async {
    if (!Platform.isAndroid || _contact.phones.isEmpty) return;
    setState(() => _loadingBlocked = true);
    try {
      final available = await FlutterContacts.blockedNumbers.isAvailable();
      if (!available) {
        setState(() {
          _canBlock = false;
          _loadingBlocked = false;
        });
        return;
      }
      setState(() => _canBlock = true);
      final status = <String, bool>{};
      for (final p in _contact.phones) {
        try {
          status[p.number] = await FlutterContacts.blockedNumbers.isBlocked(
            p.number,
          );
        } catch (_) {
          status[p.number] = false;
        }
      }
      if (mounted) {
        setState(() {
          _initialBlocked = status;
          _loadingBlocked = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _canBlock = false;
          _loadingBlocked = false;
        });
      }
    }
  }

  Future<void> _loadGroups() async {
    setState(() => _loadingGroups = true);
    try {
      List<Group> allGroups;
      if (_isNew || _contact.id == null) {
        // For new contacts, filter by the selected account (defaults to default account)
        final accountToUse = _selectedAccount ?? _defaultAccount;
        if (accountToUse != null) {
          allGroups = await FlutterContacts.groups.getAll(
            accounts: [accountToUse],
          );
        } else {
          // If no account selected, get all groups (fallback)
          allGroups = await FlutterContacts.groups.getAll();
        }
        setState(() {
          _allGroups = allGroups;
          _selectedGroupIds = {};
          _initialGroupIds = {};
          _loadingGroups = false;
        });
        return;
      }
      // For existing contacts, show groups from all accounts the contact belongs to
      final contactAccounts = _contact.metadata?.accounts ?? [];
      allGroups = await FlutterContacts.groups.getAll(
        accounts: contactAccounts.isNotEmpty ? contactAccounts : null,
      );
      final contactGroups = await FlutterContacts.groups.getOf(_contact.id!);
      final groupIds = contactGroups
          .map((g) => g.id)
          .whereType<String>()
          .toSet();
      if (mounted) {
        setState(() {
          _allGroups = allGroups;
          _selectedGroupIds = Set.from(groupIds);
          _initialGroupIds = Set.from(groupIds);
          _loadingGroups = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingGroups = false;
        });
      }
    }
  }

  void _toggleGroup(String groupId) {
    setState(() {
      if (_selectedGroupIds.contains(groupId)) {
        _selectedGroupIds.remove(groupId);
      } else {
        _selectedGroupIds.add(groupId);
      }
    });
  }

  bool _isBlocked(String num) {
    if (_toBlock.contains(num)) return true;
    if (_toUnblock.contains(num)) return false;
    return _initialBlocked[num] == true;
  }

  void _toggleBlock(String num) => setState(() {
    _toUnblock.remove(num);
    _toBlock.remove(num);
    if (_isBlocked(num)) {
      _toUnblock.add(num);
    } else {
      _toBlock.add(num);
    }
  });

  Future<void> _loadRingtoneTitle(String uri) async {
    try {
      final r = await FlutterContacts.ringtones.get(uri, withMetadata: true);
      if (mounted && r != null) {
        setState(
          () => _ringtoneTitle =
              r.title ?? r.mediaTitle ?? r.displayName ?? 'Unknown Ringtone',
        );
      }
    } catch (_) {}
  }

  Future<void> _pickRingtone() async {
    try {
      final uri = await FlutterContacts.ringtones.pick(
        RingtoneType.ringtone,
        existingUri: _ringtoneController.text.isEmpty
            ? null
            : _ringtoneController.text,
      );
      if (uri != null && mounted) {
        setState(() {
          _ringtoneController.text = uri;
          _ringtoneTitle = null;
        });
        await _loadRingtoneTitle(uri);
      }
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, e);
      }
    }
  }

  Future<void> _pickImage() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (img != null) {
      final bytes = await img.readAsBytes();
      setState(() {
        _photoData = bytes;
        _displayPhoto = bytes;
        _contact = ContactModifiers.replacePhoto(_contact, bytes);
      });
    }
  }

  Future<void> _takePhoto() async {
    final img = await ImagePicker().pickImage(source: ImageSource.camera);
    if (img != null) {
      final bytes = await img.readAsBytes();
      setState(() {
        _displayPhoto = bytes;
        _photoData = bytes;
        _contact = ContactModifiers.replacePhoto(_contact, bytes);
        _processing = true;
      });
      final fixed = Platform.isAndroid
          ? await compute(fixImageOrientationIsolate, bytes)
          : bytes;
      setState(() {
        _photoData = fixed;
        _displayPhoto = fixed;
        _contact = ContactModifiers.replacePhoto(_contact, fixed);
        _processing = false;
      });
    }
  }

  void _deletePhoto() {
    setState(() {
      _photoData = null;
      _displayPhoto = null;
      _contact = ContactModifiers.deletePhoto(_contact);
    });
  }

  Future<void> _showPhotoOptions() async {
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(ctx);
                _takePhoto();
              },
            ),
            if (_photoData != null)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  'Delete Photo',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _deletePhoto();
                },
              ),
          ],
        ),
      ),
    );
  }

  String _formatEvent(Event e) {
    final year = e.year ?? DateTime.now().year;
    final date = DateTime(year, e.month, e.day);
    return e.year != null
        ? DateFormat('MMM d, y').format(date)
        : DateFormat('MMM d').format(date);
  }

  void _save() {
    final name = ContactFormHelpers.buildNameFromControllers(_nameControllers);
    final orgs = ContactFormHelpers.buildOrganizationsFromControllers(
      _orgControllers,
      _contact.organizations,
    );
    final notes = (Platform.isIOS && !FlutterContacts.config.enableIosNotes)
        ? _contact
              .notes // Preserve existing notes on iOS if not enabled (don't allow editing)
        : (_noteController.text.isNotEmpty
              ? (_contact.notes.isEmpty
                    ? ContactFormHelpers.buildNotesFromController(
                        _noteController,
                      )
                    : [_contact.notes[0].copyWith(note: _noteController.text)])
              : <Note>[]);
    final photo = ContactFormHelpers.buildPhotoFromData(_photoData);

    final androidData = Platform.isAndroid
        ? AndroidData(
            isFavorite: _favorite,
            sendToVoicemail: _voicemail,
            customRingtone: _ringtoneController.text.isEmpty
                ? null
                : _ringtoneController.text,
            lastUpdatedTimestamp: _contact.android?.lastUpdatedTimestamp,
            identifiers: _contact.android?.identifiers,
            debugData: _contact.android?.debugData,
          )
        : _contact.android;
    _contact = _contact.copyWith(
      name: name,
      organizations: orgs,
      notes: notes,
      photo: photo,
      android: androidData,
    );
    _saveToDevice();
  }

  Future<void> _applyBlocking() async {
    if (!Platform.isAndroid ||
        !_canBlock ||
        (_toBlock.isEmpty && _toUnblock.isEmpty)) {
      return;
    }
    try {
      if (!(await FlutterContacts.blockedNumbers.isAvailable())) {
        return;
      }
      if (_toBlock.isNotEmpty) {
        await FlutterContacts.blockedNumbers.blockAll(_toBlock.toList());
      }
      if (_toUnblock.isNotEmpty) {
        await FlutterContacts.blockedNumbers.unblockAll(_toUnblock.toList());
      }
    } catch (e) {
      if (mounted) UIHelpers.showError(context, e);
    }
  }

  Future<void> _applyGroups(String? contactId) async {
    if (contactId == null) return;
    try {
      if (_isNew) {
        // For new contacts, add to all selected groups
        for (final groupId in _selectedGroupIds) {
          await FlutterContacts.groups.addContacts(
            groupId: groupId,
            contactIds: [contactId],
          );
        }
      } else {
        // For existing contacts, add/remove as needed
        final toAdd = _selectedGroupIds.difference(_initialGroupIds);
        final toRemove = _initialGroupIds.difference(_selectedGroupIds);
        for (final groupId in toAdd) {
          await FlutterContacts.groups.addContacts(
            groupId: groupId,
            contactIds: [contactId],
          );
        }
        for (final groupId in toRemove) {
          await FlutterContacts.groups.removeContacts(
            groupId: groupId,
            contactIds: [contactId],
          );
        }
      }
    } catch (e) {
      if (mounted) UIHelpers.showError(context, e);
    }
  }

  Future<void> _saveToDevice() async {
    try {
      String? id;
      if (_isNew) {
        id = await FlutterContacts.create(_contact, account: _selectedAccount);
      } else {
        id = _contact.id;
        final full = await FlutterContacts.get(
          _contact.id!,
          properties: ContactProperties.all,
        );
        if (full == null) throw Exception('Contact not found');
        final androidData = Platform.isAndroid && _contact.android != null
            ? AndroidData(
                isFavorite: _contact.android!.isFavorite,
                sendToVoicemail: _contact.android!.sendToVoicemail,
                customRingtone: _contact.android!.customRingtone,
                lastUpdatedTimestamp: full.android?.lastUpdatedTimestamp,
                identifiers: full.android?.identifiers,
                debugData: full.android?.debugData,
              )
            : full.android;
        final updatedContact = full.copyWith(
          name: _contact.name,
          phones: _contact.phones,
          emails: _contact.emails,
          addresses: _contact.addresses,
          organizations: _contact.organizations,
          websites: _contact.websites,
          socialMedias: _contact.socialMedias,
          events: _contact.events,
          relations: _contact.relations,
          notes: _contact.notes,
          clearPhoto: _contact.photo == null,
          photo: _contact.photo,
          android: androidData,
        );
        await FlutterContacts.update(updatedContact);
      }
      await _applyBlocking();
      await _applyGroups(id);
      if (mounted) {
        Navigator.pop(context, id);
      }
    } catch (e) {
      if (mounted) UIHelpers.showError(context, e);
    }
  }

  Widget _textField(String key, String label, {bool required = false}) =>
      TextField(
        controller: _nameControllers[key] ?? _orgControllers[key],
        decoration: InputDecoration(labelText: required ? '$label *' : label),
        textCapitalization: TextCapitalization.words,
        autocorrect: false,
        onChanged: (_) => setState(() {}),
      );

  Widget _phoneItem(int i, Phone phone) {
    return item_builder.buildPhoneItem(
      index: i,
      phone: phone,
      canBlock: _canBlock,
      loadingBlocked: _loadingBlocked,
      isBlocked: _isBlocked,
      onToggleBlock: _toggleBlock,
      onEdit: (index, updatedPhone) async {
        final result = await showPhoneDialog(context, phone: updatedPhone);
        if (result != null) {
          setState(() {
            _contact = ContactModifiers.updatePhone(_contact, index, result);
          });
        }
      },
      onDelete: (index) => setState(() {
        _contact = ContactModifiers.removePhone(_contact, index);
      }),
      onTogglePrimary: (index) {
        setState(() {
          _contact = ContactModifiers.setPhonePrimary(_contact, index);
        });
      },
    );
  }

  Widget _emailItem(int i, Email email) {
    return item_builder.buildEmailItem(
      index: i,
      email: email,
      onEdit: (index, updatedEmail) async {
        final result = await showEmailDialog(context, email: updatedEmail);
        if (result != null) {
          setState(() {
            _contact = ContactModifiers.updateEmail(_contact, index, result);
          });
        }
      },
      onDelete: (index) => setState(() {
        _contact = ContactModifiers.removeEmail(_contact, index);
      }),
      onTogglePrimary: (index) {
        setState(() {
          _contact = ContactModifiers.setEmailPrimary(_contact, index);
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_isNew ? 'New Contact' : 'Edit Contact'),
      bottom: _isNew && !_loadingAccounts && _accounts.isNotEmpty
          ? PreferredSize(
              preferredSize: const Size.fromHeight(56),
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
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: AccountSelector(
                    accounts: _accounts,
                    selectedAccount: _selectedAccount,
                    defaultAccount: _defaultAccount,
                    onChanged: (a) {
                      setState(() => _selectedAccount = a);
                      // Reload groups when account changes
                      _loadGroups();
                    },
                  ),
                ),
              ),
            )
          : null,
      actions: [
        IgnorePointer(
          ignoring: _processing,
          child: Opacity(
            opacity: _processing ? 0.5 : 1.0,
            child: TextButton(
              onPressed: _save,
              child: const Text(
                'Save',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
    body: Form(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: IgnorePointer(
              ignoring: _processing,
              child: Opacity(
                opacity: _processing ? 0.6 : 1.0,
                child: GestureDetector(
                  onTap: _showPhotoOptions,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: Colors.blue.shade400,
                        backgroundImage: _displayPhoto != null
                            ? MemoryImage(_displayPhoto!)
                            : null,
                        child: _displayPhoto == null
                            ? Text(
                                (_nameControllers['given']!.text.isNotEmpty
                                        ? _nameControllers['given']!.text[0]
                                        : '?')
                                    .toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 48,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                            : null,
                      ),
                      if (_processing)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.3),
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (!_processing)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Colors.blue,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (Platform.isAndroid)
            Center(
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _favorite = !_favorite),
                icon: Icon(
                  _favorite ? Icons.star : Icons.star_outline,
                  color: _favorite ? Colors.amber : Colors.grey,
                ),
                label: Text(
                  _favorite ? 'Remove from favorites' : 'Add to favorites',
                  style: TextStyle(
                    color: _favorite ? Colors.amber : Colors.grey,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  side: BorderSide(
                    color: _favorite ? Colors.amber : Colors.grey,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          if (Platform.isAndroid) const SizedBox(height: 24),
          ExpandableSection(
            title: 'Name',
            initiallyExpanded: _nameExpanded,
            mainFields: [
              _textField('given', 'First Name', required: true),
              const SizedBox(height: 12),
              _textField('family', 'Last Name'),
            ],
            additionalFields: [
              const SizedBox(height: 12),
              _textField('prefix', 'Prefix (Mr, Ms, Dr)'),
              const SizedBox(height: 12),
              _textField('middle', 'Middle Name'),
              const SizedBox(height: 12),
              _textField('suffix', 'Suffix (Jr, Sr, III)'),
              const SizedBox(height: 12),
              _textField('nickname', 'Nickname'),
              if (Platform.isIOS || Platform.isMacOS) ...[
                const SizedBox(height: 12),
                _textField('previous', 'Previous Family Name'),
              ],
              const SizedBox(height: 12),
              _textField('phoneticGiven', 'Phonetic First Name'),
              const SizedBox(height: 12),
              _textField('phoneticMiddle', 'Phonetic Middle Name'),
              const SizedBox(height: 12),
              _textField('phoneticFamily', 'Phonetic Last Name'),
            ],
            isFieldVisible: (i) {
              final fields = [
                'prefix',
                'middle',
                'suffix',
                'nickname',
                if (Platform.isIOS || Platform.isMacOS) 'previous',
                'phoneticGiven',
                'phoneticMiddle',
                'phoneticFamily',
              ];
              final idx = i ~/ 2;
              if (idx >= fields.length) {
                return false;
              }
              if (i % 2 == 0) {
                return _nameControllers[fields[idx]]!.text.isNotEmpty;
              }
              return _nameControllers[fields[idx]]!.text.isNotEmpty;
            },
          ),
          const SizedBox(height: 24),
          SectionTitle('Phone Numbers'),
          ..._contact.phones.asMap().entries.map(
            (e) => _phoneItem(e.key, e.value),
          ),
          AddButton(
            onPressed: () async {
              final result = await showPhoneDialog(context);
              if (result != null) {
                setState(() {
                  _contact = ContactModifiers.addPhone(_contact, result);
                });
              }
            },
          ),
          const SizedBox(height: 24),
          SectionTitle('Email Addresses'),
          ..._contact.emails.asMap().entries.map(
            (e) => _emailItem(e.key, e.value),
          ),
          AddButton(
            onPressed: () async {
              final result = await showEmailDialog(context);
              if (result != null) {
                setState(() {
                  _contact = ContactModifiers.addEmail(_contact, result);
                });
              }
            },
          ),
          const SizedBox(height: 24),
          SectionTitle('Addresses'),
          EditableListField<Address>(
            items: _contact.addresses,
            labelBuilder: (a) => item_builder.getLabelText(a.label),
            valueBuilder: (a) =>
                a.formatted ??
                [a.street, a.city, a.state].whereType<String>().join(', '),
            onAdd: () async {
              final result = await showAddressDialog(context);
              if (result != null) {
                setState(() {
                  _contact = ContactModifiers.addAddress(_contact, result);
                });
              }
            },
            onEdit: (i) async {
              final result = await showAddressDialog(
                context,
                address: _contact.addresses[i],
              );
              if (result != null) {
                setState(() {
                  _contact = ContactModifiers.updateAddress(
                    _contact,
                    i,
                    result,
                  );
                });
              }
            },
            onDelete: (i) => setState(() {
              _contact = ContactModifiers.removeAddress(_contact, i);
            }),
          ),
          const SizedBox(height: 24),
          SectionTitle('Websites'),
          EditableListField<Website>(
            items: _contact.websites,
            labelBuilder: (w) => item_builder.getLabelText(w.label),
            valueBuilder: (w) => w.url,
            onAdd: () async {
              final result = await showWebsiteDialog(context);
              if (result != null) {
                setState(() {
                  _contact = ContactModifiers.addWebsite(_contact, result);
                });
              }
            },
            onEdit: (i) async {
              final result = await showWebsiteDialog(
                context,
                website: _contact.websites[i],
              );
              if (result != null) {
                setState(() {
                  _contact = ContactModifiers.updateWebsite(
                    _contact,
                    i,
                    result,
                  );
                });
              }
            },
            onDelete: (i) => setState(() {
              _contact = ContactModifiers.removeWebsite(_contact, i);
            }),
          ),
          const SizedBox(height: 24),
          SectionTitle('Social Media'),
          EditableListField<SocialMedia>(
            items: _contact.socialMedias,
            labelBuilder: (s) => item_builder.getLabelText(s.label),
            valueBuilder: (s) => s.username,
            onAdd: () async {
              final result = await showSocialMediaDialog(context);
              if (result != null) {
                setState(() {
                  _contact = ContactModifiers.addSocialMedia(_contact, result);
                });
              }
            },
            onEdit: (i) async {
              final result = await showSocialMediaDialog(
                context,
                socialMedia: _contact.socialMedias[i],
              );
              if (result != null) {
                setState(() {
                  _contact = ContactModifiers.updateSocialMedia(
                    _contact,
                    i,
                    result,
                  );
                });
              }
            },
            onDelete: (i) => setState(() {
              _contact = ContactModifiers.removeSocialMedia(_contact, i);
            }),
          ),
          const SizedBox(height: 24),
          SectionTitle('Events'),
          EditableListField<Event>(
            items: _contact.events,
            labelBuilder: (e) => item_builder.getLabelText(e.label),
            valueBuilder: _formatEvent,
            onAdd: () async {
              final result = await showEventDialog(context);
              if (result != null) {
                setState(() {
                  _contact = ContactModifiers.addEvent(_contact, result);
                });
              }
            },
            onEdit: (i) async {
              final result = await showEventDialog(
                context,
                event: _contact.events[i],
              );
              if (result != null) {
                setState(() {
                  _contact = ContactModifiers.updateEvent(_contact, i, result);
                });
              }
            },
            onDelete: (i) => setState(() {
              _contact = ContactModifiers.removeEvent(_contact, i);
            }),
          ),
          const SizedBox(height: 24),
          SectionTitle('Relations'),
          EditableListField<Relation>(
            items: _contact.relations,
            labelBuilder: (r) => item_builder.getLabelText(r.label),
            valueBuilder: (r) => r.name,
            onAdd: () async {
              final result = await showRelationDialog(context);
              if (result != null) {
                setState(() => _contact.relations.add(result));
              }
            },
            onEdit: (i) async {
              final result = await showRelationDialog(
                context,
                relation: _contact.relations[i],
              );
              if (result != null) {
                setState(() {
                  _contact = ContactModifiers.updateRelation(
                    _contact,
                    i,
                    result,
                  );
                });
              }
            },
            onDelete: (i) => setState(() {
              _contact = ContactModifiers.removeRelation(_contact, i);
            }),
          ),
          const SizedBox(height: 24),
          ExpandableSection(
            title: 'Organization',
            initiallyExpanded: _orgExpanded,
            mainFields: [
              TextField(
                controller: _orgControllers['company'],
                decoration: const InputDecoration(labelText: 'Company'),
                textCapitalization: TextCapitalization.words,
                autocorrect: false,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _orgControllers['title'],
                decoration: const InputDecoration(labelText: 'Job Title'),
                textCapitalization: TextCapitalization.words,
                autocorrect: false,
              ),
            ],
            additionalFields: [
              const SizedBox(height: 12),
              _textField('department', 'Department'),
              const SizedBox(height: 12),
              _textField('phonetic', 'Phonetic Organization Name'),
              if (Platform.isAndroid) ...[
                const SizedBox(height: 12),
                _textField('jobDesc', 'Job Description'),
                const SizedBox(height: 12),
                _textField('symbol', 'Symbol'),
                const SizedBox(height: 12),
                _textField('office', 'Office Location'),
              ],
            ],
            isFieldVisible: (i) {
              final fields = [
                'department',
                'phonetic',
                if (Platform.isAndroid) 'jobDesc',
                'symbol',
                'office',
              ];
              final idx = i ~/ 2;
              if (idx >= fields.length) return false;
              return _orgControllers[fields[idx]]!.text.isNotEmpty;
            },
          ),
          if (!Platform.isIOS || FlutterContacts.config.enableIosNotes) ...[
            const SizedBox(height: 24),
            SectionTitle('Notes'),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(labelText: 'Note'),
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              autocorrect: false,
            ),
          ],
          const SizedBox(height: 24),
          SectionTitle('Groups'),
          if (_loadingGroups)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_allGroups.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No groups available',
                style: TextStyle(color: Colors.grey.shade400),
              ),
            )
          else
            ..._allGroups.map((group) {
              final isSelected =
                  group.id != null && _selectedGroupIds.contains(group.id);
              return CheckboxListTile(
                title: Text(group.name),
                subtitle: group.account != null
                    ? Text(
                        group.account!.name,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      )
                    : null,
                value: isSelected,
                onChanged: group.id == null
                    ? null
                    : (value) => _toggleGroup(group.id!),
                activeColor: Colors.blue.shade300,
              );
            }),
          const SizedBox(height: 24),
          if (Platform.isAndroid) ...[
            SectionTitle('Send to Voicemail'),
            SwitchListTile(
              title: const Text('Send calls to voicemail'),
              subtitle: const Text(
                'Calls from this contact will be sent directly to voicemail',
              ),
              value: _voicemail,
              onChanged: (v) => setState(() => _voicemail = v),
            ),
            const SizedBox(height: 24),
            SectionTitle('Custom Ringtone'),
            Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade800.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade700, width: 1),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _pickRingtone,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade400.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.music_note,
                            size: 24,
                            color: Colors.blue.shade300,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _ringtoneTitle ?? 'No ringtone selected',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: _ringtoneTitle != null
                                      ? Colors.white
                                      : Colors.grey.shade400,
                                ),
                              ),
                              if (_ringtoneTitle != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Tap to change',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade400,
                                  ),
                                ),
                              ] else
                                const SizedBox(height: 4),
                            ],
                          ),
                        ),
                        if (_ringtoneController.text.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => setState(() {
                              _ringtoneController.clear();
                              _ringtoneTitle = null;
                            }),
                            tooltip: 'Delete ringtone',
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ],
      ),
    ),
  );
}
