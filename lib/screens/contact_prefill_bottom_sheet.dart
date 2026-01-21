import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/contact/contact.dart';
import 'package:flutter_contacts/models/properties/name.dart';
import 'package:flutter_contacts/models/properties/phone.dart';
import 'package:flutter_contacts/models/properties/email.dart';
import 'package:flutter_contacts/models/properties/address.dart';
import 'package:flutter_contacts/models/properties/organization.dart';
import 'package:flutter_contacts/models/properties/website.dart';
import 'package:flutter_contacts/models/properties/social_media.dart';
import 'package:flutter_contacts/models/properties/event.dart';
import 'package:flutter_contacts/models/properties/relation.dart';
import 'package:flutter_contacts/models/properties/note.dart';
import 'package:flutter_contacts/models/labels/label.dart';
import 'package:intl/intl.dart';
import '../widgets/common/editable_list_field.dart';
import '../widgets/common/expandable_section.dart';
import '../widgets/common/section_title.dart';
import '../widgets/dialogs/phone_dialog.dart';
import '../widgets/dialogs/email_dialog.dart';
import '../widgets/dialogs/address_dialog.dart';
import '../widgets/dialogs/website_dialog.dart';
import '../widgets/dialogs/social_media_dialog.dart';
import '../widgets/dialogs/event_dialog.dart';
import '../widgets/dialogs/relation_dialog.dart';
import '../utils/contact_modifiers.dart';

class ContactPrefillBottomSheet extends StatefulWidget {
  const ContactPrefillBottomSheet({super.key});

  @override
  State<ContactPrefillBottomSheet> createState() =>
      _ContactPrefillBottomSheetState();
}

class _ContactPrefillBottomSheetState extends State<ContactPrefillBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late Contact _contact;

  // Name fields
  final _prefixController = TextEditingController();
  final _givenNameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _familyNameController = TextEditingController();
  final _suffixController = TextEditingController();
  final _nicknameController = TextEditingController();
  final _previousFamilyNameController = TextEditingController();
  final _phoneticGivenNameController = TextEditingController();
  final _phoneticMiddleNameController = TextEditingController();
  final _phoneticFamilyNameController = TextEditingController();

  // Organization fields
  final _companyController = TextEditingController();
  final _titleController = TextEditingController();
  final _departmentController = TextEditingController();
  final _phoneticOrganizationNameController = TextEditingController();
  final _jobDescriptionController = TextEditingController();
  final _symbolController = TextEditingController();
  final _officeLocationController = TextEditingController();

  // Note field
  final _noteController = TextEditingController();

  // Expanded sections state
  final bool _nameExpanded = false;
  final bool _organizationExpanded = false;

  @override
  void initState() {
    super.initState();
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
  }

  @override
  void dispose() {
    _prefixController.dispose();
    _givenNameController.dispose();
    _middleNameController.dispose();
    _familyNameController.dispose();
    _suffixController.dispose();
    _nicknameController.dispose();
    _previousFamilyNameController.dispose();
    _phoneticGivenNameController.dispose();
    _phoneticMiddleNameController.dispose();
    _phoneticFamilyNameController.dispose();
    _companyController.dispose();
    _titleController.dispose();
    _departmentController.dispose();
    _phoneticOrganizationNameController.dispose();
    _jobDescriptionController.dispose();
    _symbolController.dispose();
    _officeLocationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _getLabelText<T extends Enum>(Label<T> label) {
    if (label.customLabel != null && label.customLabel!.isNotEmpty) {
      return label.customLabel!;
    }
    return label.label.name;
  }

  String _formatEventDate(Event event) {
    final year = event.year ?? DateTime.now().year;
    final date = DateTime(year, event.month, event.day);

    if (event.year != null) {
      return DateFormat('MMM d, y').format(date);
    } else {
      return DateFormat('MMM d').format(date);
    }
  }

  void _updateContact() {
    // Update name
    final name = Name(
      prefix: _prefixController.text.isEmpty ? null : _prefixController.text,
      first: _givenNameController.text.isEmpty
          ? null
          : _givenNameController.text,
      middle: _middleNameController.text.isEmpty
          ? null
          : _middleNameController.text,
      last: _familyNameController.text.isEmpty
          ? null
          : _familyNameController.text,
      suffix: _suffixController.text.isEmpty ? null : _suffixController.text,
      nickname: _nicknameController.text.isEmpty
          ? null
          : _nicknameController.text,
      previousFamilyName: _previousFamilyNameController.text.isEmpty
          ? null
          : _previousFamilyNameController.text,
      phoneticFirst: _phoneticGivenNameController.text.isEmpty
          ? null
          : _phoneticGivenNameController.text,
      phoneticMiddle: _phoneticMiddleNameController.text.isEmpty
          ? null
          : _phoneticMiddleNameController.text,
      phoneticLast: _phoneticFamilyNameController.text.isEmpty
          ? null
          : _phoneticFamilyNameController.text,
    );

    // Update organizations
    final organizations =
        (_companyController.text.isNotEmpty ||
            _titleController.text.isNotEmpty ||
            _departmentController.text.isNotEmpty ||
            _phoneticOrganizationNameController.text.isNotEmpty ||
            _jobDescriptionController.text.isNotEmpty ||
            _symbolController.text.isNotEmpty ||
            _officeLocationController.text.isNotEmpty)
        ? [
            Organization(
              name: _companyController.text.isEmpty
                  ? null
                  : _companyController.text,
              jobTitle: _titleController.text.isEmpty
                  ? null
                  : _titleController.text,
              departmentName: _departmentController.text.isEmpty
                  ? null
                  : _departmentController.text,
              phoneticName: _phoneticOrganizationNameController.text.isEmpty
                  ? null
                  : _phoneticOrganizationNameController.text,
              jobDescription: _jobDescriptionController.text.isEmpty
                  ? null
                  : _jobDescriptionController.text,
              symbol: _symbolController.text.isEmpty
                  ? null
                  : _symbolController.text,
              officeLocation: _officeLocationController.text.isEmpty
                  ? null
                  : _officeLocationController.text,
            ),
          ]
        : <Organization>[];

    // Update notes
    final notes = _noteController.text.isNotEmpty
        ? [Note(note: _noteController.text)]
        : <Note>[];

    // Create new contact with updated values
    _contact = Contact(
      id: _contact.id,
      displayName: _contact.displayName,
      photo: _contact.photo,
      name: name,
      phones: _contact.phones,
      emails: _contact.emails,
      addresses: _contact.addresses,
      organizations: organizations,
      websites: _contact.websites,
      socialMedias: _contact.socialMedias,
      events: _contact.events,
      relations: _contact.relations,
      notes: notes,
      isFavorite: _contact.isFavorite,
      customRingtone: _contact.customRingtone,
      sendToVoicemail: _contact.sendToVoicemail,
      debugData: _contact.debugData,
      metadata: _contact.metadata,
    );
  }

  void _onInsert() {
    _updateContact();
    Navigator.pop(context, _contact);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text(
                  'Pre-fill Contact',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: _onInsert,
                  child: const Text('Insert'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Form content
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Name section
                  ExpandableSection(
                    title: 'Name',
                    initiallyExpanded: _nameExpanded,
                    mainFields: [
                      TextField(
                        controller: _givenNameController,
                        decoration: const InputDecoration(
                          labelText: 'First Name',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _familyNameController,
                        decoration: const InputDecoration(
                          labelText: 'Last Name',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                    additionalFields: [
                      const SizedBox(height: 12),
                      TextField(
                        controller: _prefixController,
                        decoration: const InputDecoration(
                          labelText: 'Prefix (Mr, Ms, Dr)',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _middleNameController,
                        decoration: const InputDecoration(
                          labelText: 'Middle Name',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _suffixController,
                        decoration: const InputDecoration(
                          labelText: 'Suffix (Jr, Sr, III)',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _nicknameController,
                        decoration: const InputDecoration(
                          labelText: 'Nickname',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                      if (Platform.isIOS || Platform.isMacOS) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _previousFamilyNameController,
                          decoration: const InputDecoration(
                            labelText:
                                'Previous Family Name (e.g., Maiden Name)',
                          ),
                          textCapitalization: TextCapitalization.words,
                          autocorrect: false,
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phoneticGivenNameController,
                        decoration: const InputDecoration(
                          labelText: 'Phonetic First Name',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phoneticMiddleNameController,
                        decoration: const InputDecoration(
                          labelText: 'Phonetic Middle Name',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phoneticFamilyNameController,
                        decoration: const InputDecoration(
                          labelText: 'Phonetic Last Name',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                    isFieldVisible: (index) {
                      final hasPhonetic =
                          _phoneticGivenNameController.text.isNotEmpty ||
                          _phoneticMiddleNameController.text.isNotEmpty ||
                          _phoneticFamilyNameController.text.isNotEmpty;

                      if (Platform.isIOS || Platform.isMacOS) {
                        switch (index) {
                          case 0:
                            return _prefixController.text.isNotEmpty;
                          case 1:
                            return _prefixController.text.isNotEmpty;
                          case 2:
                            return _middleNameController.text.isNotEmpty;
                          case 3:
                            return _middleNameController.text.isNotEmpty;
                          case 4:
                            return _suffixController.text.isNotEmpty;
                          case 5:
                            return _suffixController.text.isNotEmpty;
                          case 6:
                            return _nicknameController.text.isNotEmpty;
                          case 7:
                            return _nicknameController.text.isNotEmpty;
                          case 8:
                            return _previousFamilyNameController
                                .text
                                .isNotEmpty;
                          case 9:
                            return _previousFamilyNameController
                                .text
                                .isNotEmpty;
                          case 10:
                            return hasPhonetic;
                          case 11:
                            return _phoneticGivenNameController.text.isNotEmpty;
                          case 12:
                            return _phoneticMiddleNameController
                                .text
                                .isNotEmpty;
                          case 13:
                            return _phoneticMiddleNameController
                                .text
                                .isNotEmpty;
                          case 14:
                            return _phoneticFamilyNameController
                                .text
                                .isNotEmpty;
                          case 15:
                            return _phoneticFamilyNameController
                                .text
                                .isNotEmpty;
                          default:
                            return false;
                        }
                      } else {
                        switch (index) {
                          case 0:
                            return _prefixController.text.isNotEmpty;
                          case 1:
                            return _prefixController.text.isNotEmpty;
                          case 2:
                            return _middleNameController.text.isNotEmpty;
                          case 3:
                            return _middleNameController.text.isNotEmpty;
                          case 4:
                            return _suffixController.text.isNotEmpty;
                          case 5:
                            return _suffixController.text.isNotEmpty;
                          case 6:
                            return _nicknameController.text.isNotEmpty;
                          case 7:
                            return _nicknameController.text.isNotEmpty;
                          case 8:
                            return hasPhonetic;
                          case 9:
                            return _phoneticGivenNameController.text.isNotEmpty;
                          case 10:
                            return _phoneticMiddleNameController
                                .text
                                .isNotEmpty;
                          case 11:
                            return _phoneticMiddleNameController
                                .text
                                .isNotEmpty;
                          case 12:
                            return _phoneticFamilyNameController
                                .text
                                .isNotEmpty;
                          case 13:
                            return _phoneticFamilyNameController
                                .text
                                .isNotEmpty;
                          default:
                            return false;
                        }
                      }
                    },
                  ),
                  const SizedBox(height: 24),

                  // Phones
                  SectionTitle('Phone Numbers'),
                  EditableListField<Phone>(
                    items: _contact.phones,
                    labelBuilder: (phone) => _getLabelText(phone.label),
                    valueBuilder: (phone) => phone.number,
                    onAdd: () async {
                      final result = await showPhoneDialog(context);
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.addPhone(
                            _contact,
                            result,
                          );
                        });
                      }
                    },
                    onEdit: (index) async {
                      final result = await showPhoneDialog(
                        context,
                        phone: _contact.phones[index],
                      );
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.updatePhone(
                            _contact,
                            index,
                            result,
                          );
                        });
                      }
                    },
                    onDelete: (index) {
                      setState(() {
                        _contact = ContactModifiers.removePhone(
                          _contact,
                          index,
                        );
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Emails
                  SectionTitle('Email Addresses'),
                  EditableListField<Email>(
                    items: _contact.emails,
                    labelBuilder: (email) => _getLabelText(email.label),
                    valueBuilder: (email) => email.address,
                    onAdd: () async {
                      final result = await showEmailDialog(context);
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.addEmail(
                            _contact,
                            result,
                          );
                        });
                      }
                    },
                    onEdit: (index) async {
                      final result = await showEmailDialog(
                        context,
                        email: _contact.emails[index],
                      );
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.updateEmail(
                            _contact,
                            index,
                            result,
                          );
                        });
                      }
                    },
                    onDelete: (index) {
                      setState(() {
                        _contact = ContactModifiers.removeEmail(
                          _contact,
                          index,
                        );
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Addresses
                  SectionTitle('Addresses'),
                  EditableListField<Address>(
                    items: _contact.addresses,
                    labelBuilder: (address) => _getLabelText(address.label),
                    valueBuilder: (address) =>
                        address.formatted ??
                        [
                          address.street,
                          address.city,
                          address.state,
                        ].whereType<String>().join(", "),
                    onAdd: () async {
                      final result = await showAddressDialog(context);
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.addAddress(
                            _contact,
                            result,
                          );
                        });
                      }
                    },
                    onEdit: (index) async {
                      final result = await showAddressDialog(
                        context,
                        address: _contact.addresses[index],
                      );
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.updateAddress(
                            _contact,
                            index,
                            result,
                          );
                        });
                      }
                    },
                    onDelete: (index) {
                      setState(() {
                        _contact = ContactModifiers.removeAddress(
                          _contact,
                          index,
                        );
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Websites
                  SectionTitle('Websites'),
                  EditableListField<Website>(
                    items: _contact.websites,
                    labelBuilder: (website) => _getLabelText(website.label),
                    valueBuilder: (website) => website.url,
                    onAdd: () async {
                      final result = await showWebsiteDialog(context);
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.addWebsite(
                            _contact,
                            result,
                          );
                        });
                      }
                    },
                    onEdit: (index) async {
                      final result = await showWebsiteDialog(
                        context,
                        website: _contact.websites[index],
                      );
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.updateWebsite(
                            _contact,
                            index,
                            result,
                          );
                        });
                      }
                    },
                    onDelete: (index) {
                      setState(() {
                        _contact = ContactModifiers.removeWebsite(
                          _contact,
                          index,
                        );
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Social Media
                  SectionTitle('Social Media'),
                  EditableListField<SocialMedia>(
                    items: _contact.socialMedias,
                    labelBuilder: (social) => _getLabelText(social.label),
                    valueBuilder: (social) => social.username,
                    onAdd: () async {
                      final result = await showSocialMediaDialog(context);
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.addSocialMedia(
                            _contact,
                            result,
                          );
                        });
                      }
                    },
                    onEdit: (index) async {
                      final result = await showSocialMediaDialog(
                        context,
                        socialMedia: _contact.socialMedias[index],
                      );
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.updateSocialMedia(
                            _contact,
                            index,
                            result,
                          );
                        });
                      }
                    },
                    onDelete: (index) {
                      setState(() {
                        _contact = ContactModifiers.removeSocialMedia(
                          _contact,
                          index,
                        );
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Events
                  SectionTitle('Events'),
                  EditableListField<Event>(
                    items: _contact.events,
                    labelBuilder: (event) => _getLabelText(event.label),
                    valueBuilder: (event) => _formatEventDate(event),
                    onAdd: () async {
                      final result = await showEventDialog(context);
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.addEvent(
                            _contact,
                            result,
                          );
                        });
                      }
                    },
                    onEdit: (index) async {
                      final result = await showEventDialog(
                        context,
                        event: _contact.events[index],
                      );
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.updateEvent(
                            _contact,
                            index,
                            result,
                          );
                        });
                      }
                    },
                    onDelete: (index) {
                      setState(() {
                        _contact = ContactModifiers.removeEvent(
                          _contact,
                          index,
                        );
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Relations
                  SectionTitle('Relations'),
                  EditableListField<Relation>(
                    items: _contact.relations,
                    labelBuilder: (relation) => _getLabelText(relation.label),
                    valueBuilder: (relation) => relation.name,
                    onAdd: () async {
                      final result = await showRelationDialog(context);
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.addRelation(
                            _contact,
                            result,
                          );
                        });
                      }
                    },
                    onEdit: (index) async {
                      final result = await showRelationDialog(
                        context,
                        relation: _contact.relations[index],
                      );
                      if (result != null) {
                        setState(() {
                          _contact = ContactModifiers.updateRelation(
                            _contact,
                            index,
                            result,
                          );
                        });
                      }
                    },
                    onDelete: (index) {
                      setState(() {
                        _contact = ContactModifiers.removeRelation(
                          _contact,
                          index,
                        );
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Organization
                  ExpandableSection(
                    title: 'Organization',
                    initiallyExpanded: _organizationExpanded,
                    mainFields: [
                      TextField(
                        controller: _companyController,
                        decoration: const InputDecoration(labelText: 'Company'),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Job Title',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                    additionalFields: [
                      const SizedBox(height: 12),
                      TextField(
                        controller: _departmentController,
                        decoration: const InputDecoration(
                          labelText: 'Department',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phoneticOrganizationNameController,
                        decoration: const InputDecoration(
                          labelText: 'Phonetic Organization Name',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _jobDescriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Job Description',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _symbolController,
                        decoration: const InputDecoration(labelText: 'Symbol'),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _officeLocationController,
                        decoration: const InputDecoration(
                          labelText: 'Office Location',
                        ),
                        textCapitalization: TextCapitalization.words,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                    isFieldVisible: (index) {
                      switch (index) {
                        case 0:
                          return _departmentController.text.isNotEmpty;
                        case 1:
                          return _departmentController.text.isNotEmpty;
                        case 2:
                          return _phoneticOrganizationNameController
                              .text
                              .isNotEmpty;
                        case 3:
                          return _phoneticOrganizationNameController
                              .text
                              .isNotEmpty;
                        case 4:
                          return _jobDescriptionController.text.isNotEmpty;
                        case 5:
                          return _jobDescriptionController.text.isNotEmpty;
                        case 6:
                          return _symbolController.text.isNotEmpty;
                        case 7:
                          return _symbolController.text.isNotEmpty;
                        case 8:
                          return _officeLocationController.text.isNotEmpty;
                        case 9:
                          return _officeLocationController.text.isNotEmpty;
                        default:
                          return false;
                      }
                    },
                  ),
                  const SizedBox(height: 24),

                  // Notes
                  SectionTitle('Notes'),
                  TextField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: 'Note',
                      hintText: 'Enter a note',
                    ),
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    autocorrect: false,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
