import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_contacts/models/contact/contact_properties.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import '../utils/ui_helpers.dart';
import '../widgets/dialogs/delete_confirmation_dialog.dart';

class VCardScreen extends StatefulWidget {
  final List<Contact>? initialContacts;

  const VCardScreen({super.key, this.initialContacts});

  @override
  State<VCardScreen> createState() => _VCardScreenState();
}

class _VCardScreenState extends State<VCardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;
  String? _exportedVCard;
  String? _exportedFilePath;
  String? _exportedFileName;
  List<Contact>? _importedContacts;
  String? _errorMessage;
  VCardVersion _selectedVersion = VCardVersion.v3;
  bool _exportAsString = true; // true = string, false = VCF file
  List<Contact> _selectedContacts = [];

  // Import state
  String? _selectedFilePath;
  String? _selectedVCardString;
  String? _selectedFileName;
  double? _importProgress;

  // Account selection
  List<Account> _accounts = [];
  Account? _selectedAccount;
  Account? _defaultAccount;
  bool _loadingAccounts = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Pre-select initial contacts if provided
    if (widget.initialContacts != null && widget.initialContacts!.isNotEmpty) {
      _selectedContacts = List.from(widget.initialContacts!);
      // Switch to export tab if contacts are pre-selected
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _tabController.animateTo(0); // Switch to export tab
      });
    }
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    try {
      final accounts = await FlutterContacts.accounts.getAll();
      final defaultAccount = await FlutterContacts.accounts.getDefault();

      // Find the matching account instance from the accounts list
      Account? selectedAccount;
      if (defaultAccount != null && accounts.isNotEmpty) {
        try {
          selectedAccount = accounts.firstWhere(
            (account) =>
                account.name == defaultAccount.name &&
                account.type == defaultAccount.type,
          );
        } catch (e) {
          // If default account not found in accounts list, use the first account or null
          selectedAccount = accounts.isNotEmpty ? accounts.first : null;
        }
      } else if (accounts.isNotEmpty) {
        // If no default account but we have accounts, use the first one
        selectedAccount = accounts.first;
      }

      setState(() {
        _accounts = accounts;
        _defaultAccount = defaultAccount;
        _selectedAccount = selectedAccount;
        _loadingAccounts = false;
      });
    } catch (e) {
      setState(() {
        _loadingAccounts = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Export methods
  Future<void> _exportContacts() async {
    if (_selectedContacts.isEmpty) return;

    setState(() {
      _isLoading = true;
      _exportedVCard = null;
      _exportedFilePath = null;
      _exportedFileName = null;
      _errorMessage = null;
    });

    try {
      // Reload all selected contacts with FULL properties before exporting
      // This ensures photos, relations, events, notes, etc. are included
      final contactIds = _selectedContacts
          .map((c) => c.id)
          .whereType<String>()
          .toList();

      final fullyLoadedContacts = <Contact>[];
      for (final id in contactIds) {
        final contact = await FlutterContacts.get(
          id,
          properties: ContactProperties.all,
        );
        if (contact != null) {
          fullyLoadedContacts.add(contact);
        }
      }

      if (fullyLoadedContacts.isEmpty) {
        throw Exception('No contacts could be loaded for export');
      }

      if (_exportAsString) {
        // Export as string
        final vCardString = fullyLoadedContacts.length == 1
            ? FlutterContacts.vCard.export(
                fullyLoadedContacts.first,
                version: _selectedVersion,
              )
            : FlutterContacts.vCard.exportAll(
                fullyLoadedContacts,
                version: _selectedVersion,
              );

        if (mounted) {
          setState(() {
            _exportedVCard = vCardString;
            _isLoading = false;
          });
        }
      } else {
        // Export to VCF file - get vCard string first, then write to file
        final vCardString = fullyLoadedContacts.length == 1
            ? FlutterContacts.vCard.export(
                fullyLoadedContacts.first,
                version: _selectedVersion,
              )
            : FlutterContacts.vCard.exportAll(
                fullyLoadedContacts,
                version: _selectedVersion,
              );

        Directory directory;

        if (Platform.isAndroid) {
          // On Android, use Downloads directory directly
          try {
            final externalDir = await getExternalStorageDirectory();
            if (externalDir != null) {
              // Extract base storage path from external directory
              final pathParts = externalDir.path.split('/');
              final emulatedIndex = pathParts.indexOf('emulated');
              if (emulatedIndex != -1 && emulatedIndex + 1 < pathParts.length) {
                final basePath = pathParts
                    .sublist(0, emulatedIndex + 2)
                    .join('/');
                directory = Directory('$basePath/Download');
              } else {
                directory = Directory('/sdcard/Download');
              }
            } else {
              directory = Directory('/storage/emulated/0/Download');
            }
          } catch (e) {
            directory = await getApplicationDocumentsDirectory();
          }
        } else if (Platform.isIOS || Platform.isMacOS) {
          directory = await getApplicationDocumentsDirectory();
        } else {
          directory = await getApplicationDocumentsDirectory();
        }

        // Ensure directory exists
        if (!await directory.exists()) {
          try {
            await directory.create(recursive: true);
            if (!await directory.exists()) {
              throw Exception('Failed to create directory: ${directory.path}');
            }
          } catch (e) {
            if (mounted) {
              UIHelpers.showInfo(
                context,
                'Could not create Downloads directory, using Documents: $e',
              );
            }
            directory = await getApplicationDocumentsDirectory();
          }
        }

        // Generate filename with timestamp
        final now = DateTime.now();
        final timestamp =
            '${now.year.toString().padLeft(4, '0')}'
            '${now.month.toString().padLeft(2, '0')}'
            '${now.day.toString().padLeft(2, '0')}_'
            '${now.hour.toString().padLeft(2, '0')}'
            '${now.minute.toString().padLeft(2, '0')}';
        final fileName = 'contacts_export_$timestamp.vcf';
        final filePath = '${directory.path}/$fileName';

        // Write vCard string to file
        final file = File(filePath);
        await file.writeAsString(vCardString);

        // Verify file was created
        if (!await file.exists()) {
          throw Exception('File was not created at: $filePath');
        }

        if (mounted) {
          setState(() {
            _exportedFilePath = filePath;
            _exportedFileName = fileName;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      Log.error('Error exporting contacts: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Error exporting contacts: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openVcfInEditor() async {
    if (_exportedFilePath == null) return;

    try {
      final file = XFile(_exportedFilePath!);
      await Share.shareXFiles([file], text: 'Contacts export');
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, 'Error opening file: $e');
      }
    }
  }

  /// Truncates photo data and unescapes vCard string for display purposes.
  String _truncatePhotoForDisplay(String vCard) {
    final lines = vCard.split('\n');
    final result = <String>[];
    bool inPhoto = false;
    int totalPhotoDataLength = 0;

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final trimmed = line.trim();

      if (trimmed.toUpperCase().startsWith('PHOTO')) {
        inPhoto = true;
        totalPhotoDataLength = 0;

        final colonIndex = trimmed.indexOf(':');
        if (colonIndex >= 0) {
          final header = trimmed.substring(0, colonIndex + 1);
          final dataStart = trimmed.substring(colonIndex + 1);
          totalPhotoDataLength += dataStart.length;

          if (dataStart.length > 50) {
            result.add(
              '$header${dataStart.substring(0, 50)}... [photo data truncated]',
            );
          } else {
            result.add(trimmed);
          }
        } else {
          result.add(trimmed);
        }
      } else if (inPhoto) {
        if (line.isNotEmpty && (line[0] == ' ' || line[0] == '\t')) {
          totalPhotoDataLength += trimmed.length;
        } else {
          if (totalPhotoDataLength > 50) {
            result.add(
              '  ... [${totalPhotoDataLength - 50} more characters of photo data]',
            );
          }
          inPhoto = false;
          result.add(line);
        }
      } else {
        result.add(line);
      }
    }

    if (inPhoto && totalPhotoDataLength > 50) {
      result.add(
        '  ... [${totalPhotoDataLength - 50} more characters of photo data]',
      );
    }

    // Unescape each line's value part for display
    final unescapedLines = result.map((line) {
      final colonIndex = line.indexOf(':');
      if (colonIndex < 0) return line;

      final header = line.substring(0, colonIndex + 1);
      final value = line.substring(colonIndex + 1);
      final unescapedValue = value
          .replaceAll('\\n', '\n')
          .replaceAll('\\,', ',')
          .replaceAll('\\;', ';')
          .replaceAll('\\\\', '\\');

      return '$header$unescapedValue';
    }).toList();

    return unescapedLines.join('\n');
  }

  Future<void> _copyVCardToClipboard() async {
    if (_exportedVCard == null) return;

    await Clipboard.setData(ClipboardData(text: _exportedVCard!));
  }

  Future<void> _showContactSelectionBottomSheet() async {
    final result = await showModalBottomSheet<List<Contact>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          _ContactSelectionBottomSheet(selectedContacts: _selectedContacts),
    );

    if (result != null && mounted) {
      setState(() {
        _selectedContacts = result;
      });
    }
  }

  // Import methods
  Future<void> _selectVcfFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['vcf'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedFilePath = result.files.single.path;
          _selectedFileName = result.files.single.name;
          _selectedVCardString = null;
          _errorMessage = null;
        });
      }
    } catch (e) {
      Log.error('Error selecting file: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Error selecting file: $e';
        });
      }
    }
  }

  Future<void> _pasteVCardString() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Paste vCard String'),
        content: TextField(
          controller: controller,
          maxLines: 10,
          decoration: const InputDecoration(
            hintText: 'Paste vCard content here...',
            border: OutlineInputBorder(),
          ),
          autocorrect: false,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Done'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      setState(() {
        _selectedVCardString = result;
        _selectedFilePath = null;
        _selectedFileName = null;
        _errorMessage = null;
      });
    }
  }

  Future<void> _importSelected() async {
    if (_selectedFilePath == null && _selectedVCardString == null) {
      return;
    }

    setState(() {
      _isLoading = true;
      _importedContacts = null;
      _errorMessage = null;
      _importProgress = 0.0;
    });

    try {
      List<Contact> contacts;

      // Parse vCard (0-30% of progress)
      if (_selectedFilePath != null) {
        setState(() => _importProgress = 0.1);
        // Read file and import
        final file = File(_selectedFilePath!);
        final vCardString = await file.readAsString();
        contacts = FlutterContacts.vCard.import(vCardString);
        setState(() => _importProgress = 0.3);
      } else {
        setState(() => _importProgress = 0.1);
        contacts = FlutterContacts.vCard.import(_selectedVCardString!);
        setState(() => _importProgress = 0.3);
      }

      // Save contacts to device with selected account (30-100% of progress)
      final savedContacts = <Contact>[];

      for (int i = 0; i < contacts.length; i++) {
        // Create the contact and get the ID directly
        final contactId = await FlutterContacts.create(
          contacts[i],
          account: _selectedAccount,
        );

        if (contactId.isNotEmpty) {
          // Fetch the full contact using the ID
          final savedContact = await FlutterContacts.get(
            contactId,
            properties: ContactProperties.all,
          );
          if (savedContact != null) {
            savedContacts.add(savedContact);
          } else {
            savedContacts.add(contacts[i]);
          }
        } else {
          savedContacts.add(contacts[i]);
        }

        // Update progress: 30% + (70% * progress through contacts)
        setState(() {
          _importProgress = 0.3 + (0.7 * (i + 1) / contacts.length);
        });
      }

      if (mounted) {
        setState(() {
          _importedContacts = savedContacts;
          _isLoading = false;
          _importProgress = 1.0;
        });
      }
    } catch (e) {
      Log.error('Error importing vCard: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Error importing vCard: $e';
          _isLoading = false;
          _importProgress = null;
        });
      }
    }
  }

  Future<void> _viewContact(Contact contact) async {
    final contactId = contact.id;
    if (contactId == null) {
      UIHelpers.showError(context, 'Contact ID is null, cannot view');
      return;
    }

    try {
      await FlutterContacts.native.showViewer(contactId);
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, 'Error viewing contact: $e');
      }
    }
  }

  Future<void> _deleteContact(Contact contact) async {
    final contactId = contact.id;
    if (contactId == null) {
      UIHelpers.showError(context, 'Contact ID is null, cannot delete');
      return;
    }

    final confirmed = await showDeleteConfirmationDialog(
      context,
      title: 'Delete Contact',
      message:
          'Are you sure you want to delete ${contact.displayName ?? 'this contact'}?',
    );

    if (confirmed != true) return;

    try {
      await FlutterContacts.delete(contactId);
      if (mounted) {
        final updatedContacts = _importedContacts
            ?.where((c) => c.id != contactId)
            .toList();

        setState(() {
          if (updatedContacts == null || updatedContacts.isEmpty) {
            _importedContacts = null;
            _selectedFilePath = null;
            _selectedVCardString = null;
            _selectedFileName = null;
            _errorMessage = null;
            _importProgress = null;
          } else {
            _importedContacts = updatedContacts;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, 'Error deleting contact: $e');
      }
    }
  }

  void _clearSelection() {
    setState(() {
      _selectedFilePath = null;
      _selectedVCardString = null;
      _selectedFileName = null;
      _importedContacts = null;
      _errorMessage = null;
      _importProgress = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('vCard Import/Export'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Export'),
            Tab(text: 'Import'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildExportTab(), _buildImportTab()],
      ),
    );
  }

  Widget _buildExportTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Contact selection card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Contact Selection',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  if (_selectedContacts.isEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _showContactSelectionBottomSheet,
                        icon: const Icon(Icons.people),
                        label: const Text('Select Contacts'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 16,
                          ),
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primary,
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.onPrimary,
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${_selectedContacts.length} contact${_selectedContacts.length == 1 ? '' : 's'} selected',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _selectedContacts.clear();
                              _exportedVCard = null;
                              _exportedFilePath = null;
                              _exportedFileName = null;
                            });
                          },
                          icon: const Icon(Icons.clear, size: 18),
                          label: const Text('Clear'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),

          // Only show settings, export button, and results when contacts are selected
          if (_selectedContacts.isNotEmpty) ...[
            const SizedBox(height: 16),

            // Settings card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Settings',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    // Version selection
                    ListTile(
                      title: const Text('vCard Version'),
                      subtitle: Text(_getVersionName(_selectedVersion)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showVersionDialog(),
                    ),
                    // Export format
                    ListTile(
                      title: const Text('Export Format'),
                      subtitle: Text(_exportAsString ? 'String' : 'VCF File'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showExportFormatDialog(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Export button
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _exportContacts,
              icon: const Icon(Icons.download),
              label: Text(
                'Export ${_selectedContacts.length} Contact${_selectedContacts.length == 1 ? '' : 's'}',
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            const SizedBox(height: 24),

            // Loading indicator
            if (_isLoading) const Center(child: CircularProgressIndicator()),

            // Error message
            if (_errorMessage != null)
              Card(
                color: Colors.red.shade900,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),

            // Exported vCard (string format)
            if (_exportedVCard != null && _exportAsString) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Exported vCard',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy),
                            onPressed: _copyVCardToClipboard,
                            tooltip: 'Copy to clipboard',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade900,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: SelectableText(
                          _truncatePhotoForDisplay(_exportedVCard!),
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // VCF file button
            if (_exportedFilePath != null && !_exportAsString) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'File saved',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.shade900.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green.shade700),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              color: Colors.green.shade300,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _exportedFileName != null
                                    ? Platform.isAndroid
                                          ? 'File saved to Downloads > $_exportedFileName'
                                          : 'File saved to On My iPhone > Flutter Contacts > $_exportedFileName'
                                    : Platform.isAndroid
                                    ? 'File saved to Downloads'
                                    : 'File saved to On My iPhone > Flutter Contacts',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.green.shade200,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _openVcfInEditor,
                          icon: const Icon(Icons.share),
                          label: const Text('Share'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildImportTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Selection phase
          if (_selectedFilePath == null &&
              _selectedVCardString == null &&
              _importedContacts == null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Import vCard',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Choose how you want to import contacts:',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _selectVcfFile,
              icon: const Icon(Icons.file_upload),
              label: const Text('Select VCF File'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _pasteVCardString,
              icon: const Icon(Icons.paste),
              label: const Text('Paste vCard String'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ],

          // Selected file/string phase
          if ((_selectedFilePath != null || _selectedVCardString != null) &&
              _importedContacts == null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Selected:',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _selectedFileName ?? 'vCard String',
                                style: Theme.of(context).textTheme.bodyMedium,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: _clearSelection,
                          tooltip: 'Clear selection',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Account selection
            if (!_loadingAccounts && _accounts.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Account',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade700),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<Account>(
                            value: _selectedAccount,
                            isExpanded: true,
                            icon: Icon(
                              Icons.arrow_drop_down,
                              color: Colors.grey.shade400,
                              size: 24,
                            ),
                            hint: const Text(
                              'Select Account',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                              ),
                            ),
                            items: _accounts.map((account) {
                              final isDefault =
                                  _defaultAccount != null &&
                                  account.name == _defaultAccount!.name &&
                                  account.type == _defaultAccount!.type;
                              return DropdownMenuItem<Account>(
                                value: account,
                                child: Row(
                                  children: [
                                    Icon(
                                      isDefault
                                          ? Icons.account_circle
                                          : Icons.account_circle_outlined,
                                      size: 20,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            account.name,
                                            style: TextStyle(
                                              fontWeight: isDefault
                                                  ? FontWeight.w600
                                                  : FontWeight.w500,
                                              color: Colors.grey.shade300,
                                              fontSize: 14,
                                            ),
                                          ),
                                          Text(
                                            isDefault
                                                ? 'Default Account • ${account.type}'
                                                : account.type,
                                            style: TextStyle(
                                              color: Colors.grey.shade500,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (Account? newValue) {
                              setState(() {
                                _selectedAccount = newValue;
                              });
                            },
                            dropdownColor: Colors.grey.shade800,
                            style: TextStyle(
                              color: Colors.grey.shade300,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _importSelected,
              icon: const Icon(Icons.download),
              label: const Text('Import'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ],

          // Progress indicator
          if (_isLoading && _importProgress != null) ...[
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    LinearProgressIndicator(value: _importProgress),
                    const SizedBox(height: 8),
                    Text(
                      'Importing contacts... ${(_importProgress! * 100).toInt()}%',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ] else if (_isLoading) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
          ],

          // Error message
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            Card(
              color: Colors.red.shade900,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],

          // Imported contacts
          if (_importedContacts != null && _importedContacts!.isNotEmpty) ...[
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Imported Contacts (${_importedContacts!.length})',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: _clearSelection,
                  icon: const Icon(Icons.clear),
                  label: const Text('Clear'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ..._importedContacts!.map(
              (contact) => _buildImportedContactCard(contact),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildImportedContactCard(Contact contact) {
    final photo = contact.photo?.thumbnail ?? contact.photo?.fullSize;

    String displayName = contact.displayName ?? 'No name';
    if (displayName == 'No name' && contact.name != null) {
      final name = contact.name!;
      final nameParts = <String>[];
      if (name.first != null) nameParts.add(name.first!);
      if (name.middle != null) nameParts.add(name.middle!);
      if (name.last != null) nameParts.add(name.last!);
      if (nameParts.isNotEmpty) {
        displayName = nameParts.join(' ');
      }
    }

    final phoneOrEmail = contact.phones.isNotEmpty
        ? contact.phones.first.number
        : (contact.emails.isNotEmpty ? contact.emails.first.address : null);
    final hasId = contact.id != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: hasId ? () => _viewContact(contact) : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundImage: photo != null ? MemoryImage(photo) : null,
                backgroundColor: Colors.blue.shade400.withValues(alpha: 0.2),
                child: photo == null
                    ? Text(
                        displayName.isNotEmpty
                            ? displayName[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade300,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (phoneOrEmail != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            contact.phones.isNotEmpty
                                ? Icons.phone
                                : Icons.email,
                            size: 16,
                            color: Colors.grey.shade500,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              phoneOrEmail,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade400,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (hasId) ...[
                IconButton(
                  icon: const Icon(Icons.visibility_outlined),
                  onPressed: () => _viewContact(contact),
                  tooltip: 'View contact',
                  color: Colors.blue.shade300,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deleteContact(contact),
                  tooltip: 'Delete contact',
                  color: Colors.red.shade400,
                ),
              ] else ...[
                Tooltip(
                  message: 'Contact ID not available',
                  child: IconButton(
                    icon: Icon(
                      Icons.visibility_outlined,
                      color: Colors.grey.shade600,
                    ),
                    onPressed: null,
                  ),
                ),
                Tooltip(
                  message: 'Contact ID not available',
                  child: IconButton(
                    icon: Icon(
                      Icons.delete_outline,
                      color: Colors.grey.shade600,
                    ),
                    onPressed: null,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showVersionDialog() {
    VCardVersion? tempVersion = _selectedVersion;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Select vCard Version'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ignore: deprecated_member_use
              RadioListTile<VCardVersion>(
                title: const Text('vCard 2.1'),
                subtitle: const Text('Legacy format'),
                value: VCardVersion.v21,
                // ignore: deprecated_member_use
                groupValue: tempVersion,
                // ignore: deprecated_member_use
                onChanged: (value) {
                  setDialogState(() => tempVersion = value);
                  setState(() => _selectedVersion = value!);
                  Navigator.pop(context);
                },
              ),
              // ignore: deprecated_member_use
              RadioListTile<VCardVersion>(
                title: const Text('vCard 3.0'),
                subtitle: const Text('Default, most compatible'),
                value: VCardVersion.v3,
                // ignore: deprecated_member_use
                groupValue: tempVersion,
                // ignore: deprecated_member_use
                onChanged: (value) {
                  setDialogState(() => tempVersion = value);
                  setState(() => _selectedVersion = value!);
                  Navigator.pop(context);
                },
              ),
              // ignore: deprecated_member_use
              RadioListTile<VCardVersion>(
                title: const Text('vCard 4.0'),
                subtitle: const Text('Modern standard'),
                value: VCardVersion.v4,
                // ignore: deprecated_member_use
                groupValue: tempVersion,
                // ignore: deprecated_member_use
                onChanged: (value) {
                  setDialogState(() => tempVersion = value);
                  setState(() => _selectedVersion = value!);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showExportFormatDialog() {
    bool? tempFormat = _exportAsString;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Select Export Format'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ignore: deprecated_member_use
              RadioListTile<bool>(
                title: const Text('String'),
                subtitle: const Text('Export as vCard text'),
                value: true,
                // ignore: deprecated_member_use
                groupValue: tempFormat,
                // ignore: deprecated_member_use
                onChanged: (value) {
                  setDialogState(() => tempFormat = value);
                  setState(() {
                    _exportAsString = value!;
                    _exportedVCard = null;
                    _exportedFilePath = null;
                    _exportedFileName = null;
                  });
                  Navigator.pop(context);
                },
              ),
              // ignore: deprecated_member_use
              RadioListTile<bool>(
                title: const Text('VCF File'),
                subtitle: const Text('Export as .vcf file'),
                value: false,
                // ignore: deprecated_member_use
                groupValue: tempFormat,
                // ignore: deprecated_member_use
                onChanged: (value) {
                  setDialogState(() => tempFormat = value);
                  setState(() {
                    _exportAsString = value!;
                    _exportedVCard = null;
                    _exportedFilePath = null;
                    _exportedFileName = null;
                  });
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getVersionName(VCardVersion version) {
    switch (version) {
      case VCardVersion.v21:
        return 'vCard 2.1';
      case VCardVersion.v3:
        return 'vCard 3.0';
      case VCardVersion.v4:
        return 'vCard 4.0';
    }
  }
}

/// Bottom sheet for selecting contacts
class _ContactSelectionBottomSheet extends StatefulWidget {
  final List<Contact> selectedContacts;

  const _ContactSelectionBottomSheet({required this.selectedContacts});

  @override
  State<_ContactSelectionBottomSheet> createState() =>
      _ContactSelectionBottomSheetState();
}

class _ContactSelectionBottomSheetState
    extends State<_ContactSelectionBottomSheet> {
  List<Contact> _contacts = [];
  Set<String> _selectedIds = {};
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.selectedContacts
        .map((c) => c.id)
        .whereType<String>()
        .toSet();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    setState(() => _isLoading = true);
    try {
      final contacts = await FlutterContacts.getAll(
        properties: {ContactProperty.name, ContactProperty.phone},
      );
      if (mounted) {
        setState(() {
          _contacts = contacts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _toggleSelection(String contactId) {
    setState(() {
      if (_selectedIds.contains(contactId)) {
        _selectedIds.remove(contactId);
      } else {
        _selectedIds.add(contactId);
      }
    });
  }

  List<Contact> get _filteredContacts {
    if (_searchQuery.isEmpty) return _contacts;
    final query = _searchQuery.toLowerCase();
    return _contacts.where((contact) {
      final name = contact.displayName?.toLowerCase() ?? '';
      final phone = contact.phones
          .map((p) => p.number.toLowerCase())
          .join(' ')
          .toLowerCase();
      return name.contains(query) || phone.contains(query);
    }).toList();
  }

  List<Contact> get _selectedContacts {
    return _contacts
        .where((c) => c.id != null && _selectedIds.contains(c.id))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = _selectedIds.length;

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Select Contacts${selectedCount > 0 ? ' ($selectedCount selected)' : ''}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search contacts...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
              autocorrect: false,
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredContacts.isEmpty
                ? Center(
                    child: Text(
                      _searchQuery.isEmpty
                          ? 'No contacts found'
                          : 'No contacts match "$_searchQuery"',
                    ),
                  )
                : ListView.builder(
                    itemCount: _filteredContacts.length,
                    itemBuilder: (context, index) {
                      final contact = _filteredContacts[index];
                      final contactId = contact.id;
                      final isSelected =
                          contactId != null && _selectedIds.contains(contactId);

                      return CheckboxListTile(
                        title: Text(contact.displayName ?? 'No name'),
                        subtitle: contact.phones.isNotEmpty
                            ? Text(contact.phones.first.number)
                            : null,
                        value: isSelected,
                        onChanged: contactId == null
                            ? null
                            : (_) => _toggleSelection(contactId),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                if (selectedCount > 0)
                  TextButton(
                    onPressed: () {
                      setState(() => _selectedIds.clear());
                    },
                    child: const Text('Clear'),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: selectedCount > 0
                      ? () {
                          Navigator.pop(context, _selectedContacts);
                        }
                      : null,
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
