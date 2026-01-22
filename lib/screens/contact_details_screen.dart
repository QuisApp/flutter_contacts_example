import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../widgets/contact_details/contact_detail_sections.dart';
import '../widgets/contact_details/contact_detail_section_card.dart';
import '../widgets/contact_details/contact_detail_app_bar.dart';
import '../utils/ui_helpers.dart';

class ContactDetailsScreen extends StatefulWidget {
  final Contact contact;
  const ContactDetailsScreen({super.key, required this.contact});

  @override
  State<ContactDetailsScreen> createState() => _ContactDetailsScreenState();
}

class _ContactDetailsScreenState extends State<ContactDetailsScreen> {
  bool _fullSize = true;
  late Contact _contact;
  final _scrollController = ScrollController();
  double _titleOpacity = 0.0;
  StreamSubscription<List<ContactChange>>? _sub;
  Map<String, bool> _blocked = {};
  bool _loadingBlocked = false;
  bool _canBlock = false;
  List<Group> _groups = [];
  bool _loadingGroups = false;
  bool _wasRouteActive = true;

  @override
  void initState() {
    super.initState();
    _contact = widget.contact;
    _scrollController.addListener(_updateOpacity);
    _setupListener();
    _loadBlocked();
    _loadGroups();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh groups when route becomes active again
    // (group membership changes don't trigger contact change events)
    if (!mounted) return;
    final route = ModalRoute.of(context);
    final isRouteActive = route?.isCurrent == true && route?.isActive == true;

    // Only refresh if route transitioned from inactive to active
    if (isRouteActive && !_wasRouteActive) {
      _loadGroups();
    }
    _wasRouteActive = isRouteActive;
  }

  @override
  void dispose() {
    _sub?.cancel();
    _scrollController.removeListener(_updateOpacity);
    _scrollController.dispose();
    super.dispose();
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
          _blocked = status;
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
    if (_contact.id == null) return;
    setState(() => _loadingGroups = true);
    try {
      final groups = await FlutterContacts.groups.getOf(_contact.id!);
      if (mounted) {
        setState(() {
          _groups = groups;
          _loadingGroups = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingGroups = false);
      }
    }
  }

  void _setupListener() {
    _sub = FlutterContacts.onContactChange.listen((events) {
      for (final e in events) {
        if (e.contactId != _contact.id) continue;
        if (!mounted) return;
        // Only handle changes if the route is currently active
        final route = ModalRoute.of(context);
        if (route?.isCurrent != true || route?.isActive != true) return;

        switch (e.type) {
          case ContactChangeType.removed:
            Navigator.pop(context);
            break;
          case ContactChangeType.updated:
          case ContactChangeType.added:
            _refresh();
            break;
        }
      }
    });
  }

  Future<void> _refresh() async {
    if (!mounted || _contact.id == null) return;
    // Only refresh if the route is currently active
    final route = ModalRoute.of(context);
    if (route?.isCurrent != true || route?.isActive != true) return;

    // Preserve scroll position
    final scrollOffset = _scrollController.hasClients
        ? _scrollController.offset
        : 0.0;

    try {
      final properties = Platform.isAndroid
          ? {...ContactProperties.all, ContactProperty.debugData}
          : ContactProperties.all;
      final contact = await FlutterContacts.get(
        _contact.id!,
        properties: properties,
      );
      if (contact != null && mounted) {
        setState(() => _contact = contact);
        await _loadBlocked();
        await _loadGroups();

        // Restore scroll position after rebuild
        if (_scrollController.hasClients && scrollOffset > 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_scrollController.hasClients && mounted) {
              _scrollController.jumpTo(scrollOffset);
            }
          });
        }
      }
    } catch (_) {}
  }

  void _updateOpacity() {
    const h = 200.0 - kToolbarHeight;
    final opacity = (_scrollController.offset / h).clamp(0.0, 1.0);
    if ((_titleOpacity - opacity).abs() > 0.01) {
      setState(() => _titleOpacity = opacity);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          ContactDetailAppBar(
            contact: _contact,
            fullSize: _fullSize,
            titleOpacity: _titleOpacity,
            onFullSizeToggle: (value) => setState(() => _fullSize = value),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_contact.android?.isFavorite == true &&
                      Platform.isAndroid)
                    buildFavoriteSection(),
                  if (_hasNameFields()) buildNameSection(_contact),
                  if (_contact.phones.isNotEmpty)
                    buildPhonesSection(
                      _contact,
                      _blocked,
                      _canBlock,
                      _loadingBlocked,
                      _blockAll,
                      _unblockAll,
                    ),
                  if (_contact.emails.isNotEmpty) buildEmailsSection(_contact),
                  if (_contact.addresses.isNotEmpty)
                    buildAddressesSection(_contact),
                  if (_contact.organizations.isNotEmpty)
                    buildOrganizationsSection(_contact),
                  if (_contact.websites.isNotEmpty)
                    buildWebsitesSection(_contact),
                  if (_contact.socialMedias.isNotEmpty)
                    buildSocialMediaSection(_contact),
                  if (_contact.events.isNotEmpty) buildEventsSection(_contact),
                  if (_contact.relations.isNotEmpty)
                    buildRelationsSection(_contact),
                  if (_contact.notes.isNotEmpty) buildNotesSection(_contact),
                  if (!_loadingGroups && _groups.isNotEmpty)
                    buildGroupsSection(_groups, _loadingGroups),
                  if (_contact.android?.sendToVoicemail == true &&
                      Platform.isAndroid)
                    buildVoicemailSection(),
                  if (_contact.android?.customRingtone != null)
                    _ringtoneSection(),
                  if (_contact.metadata?.accounts.isNotEmpty == true)
                    buildAccountsSection(_contact),
                  if (_contact.android?.lastUpdatedTimestamp != null)
                    buildLastUpdatedSection(_contact),
                  if (Platform.isAndroid &&
                      _contact.android?.identifiers?.isNotEmpty == true)
                    buildIdentifiersSection(_contact),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _hasNameFields() {
    final name = _contact.name;
    if (name == null) return false;
    return name.prefix != null ||
        name.first != null ||
        name.middle != null ||
        name.last != null ||
        name.suffix != null ||
        name.nickname != null ||
        name.previousFamilyName != null ||
        name.phoneticFirst != null ||
        name.phoneticMiddle != null ||
        name.phoneticLast != null;
  }

  Future<void> _blockAll() async {
    if (!Platform.isAndroid || !_canBlock) return;
    try {
      if (!(await FlutterContacts.blockedNumbers.isAvailable())) return;
      final nums = _contact.phones.map((p) => p.number).toList();
      await FlutterContacts.blockedNumbers.blockAll(nums);
      if (mounted) {
        await _loadBlocked();
        await _refresh();
      }
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, e);
      }
    }
  }

  Future<void> _unblockAll() async {
    if (!Platform.isAndroid || !_canBlock) return;
    try {
      if (!(await FlutterContacts.blockedNumbers.isAvailable())) return;
      final nums = _contact.phones.map((p) => p.number).toList();
      await FlutterContacts.blockedNumbers.unblockAll(nums);
      if (mounted) {
        await _loadBlocked();
        await _refresh();
      }
    } catch (e) {
      if (mounted) {
        UIHelpers.showError(context, e);
      }
    }
  }

  Widget _ringtoneSection() => ContactDetailSectionCard(
    title: 'Custom Ringtone',
    children: [
      if (Platform.isAndroid)
        _RingtoneRow(uri: _contact.android!.customRingtone!),
    ],
  );
}

class _RingtoneRow extends StatefulWidget {
  final String uri;
  const _RingtoneRow({required this.uri});

  @override
  State<_RingtoneRow> createState() => _RingtoneRowState();
}

class _RingtoneRowState extends State<_RingtoneRow> {
  Ringtone? _ringtone;
  bool _loading = true;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    if (_playing) FlutterContacts.ringtones.stop();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await FlutterContacts.ringtones.get(
        widget.uri,
        withMetadata: true,
      );
      if (mounted) {
        setState(() {
          _ringtone = r;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle() async {
    if (_playing) {
      await FlutterContacts.ringtones.stop();
      if (mounted) setState(() => _playing = false);
    } else {
      try {
        await FlutterContacts.ringtones.play(widget.uri);
        if (mounted) {
          setState(() => _playing = true);
          Future.delayed(const Duration(seconds: 5), () {
            if (mounted && _playing) {
              FlutterContacts.ringtones.stop();
              setState(() => _playing = false);
            }
          });
        }
      } catch (e) {
        if (mounted) UIHelpers.showError(context, 'Failed: $e');
      }
    }
  }

  String _typeLabel(RingtoneType? t) {
    if (t == null) return '';
    switch (t) {
      case RingtoneType.ringtone:
        return 'Call';
      case RingtoneType.notification:
        return 'Notification';
      case RingtoneType.alarm:
        return 'Alarm';
      case RingtoneType.all:
        return 'All';
    }
  }

  String _duration(int ms) {
    final s = ms ~/ 1000;
    final m = s ~/ 60;
    final r = s % 60;
    return m > 0 ? '${m}m ${r}s' : '${r}s';
  }

  String _size(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.grey.shade800.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.grey.shade700, width: 1),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.shade400.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.music_note, size: 24, color: Colors.blue.shade300),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _loading
              ? Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.grey.shade400,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Loading ringtone...',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ],
                )
              : (_ringtone?.title != null ||
                    _ringtone?.mediaTitle != null ||
                    _ringtone?.displayName != null)
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _ringtone!.title ??
                          _ringtone!.mediaTitle ??
                          _ringtone!.displayName ??
                          'Unknown Ringtone',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    if (_ringtone!.artist != null &&
                        _ringtone!.artist! != '<unknown>') ...[
                      const SizedBox(height: 4),
                      Text(
                        _ringtone!.artist!,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade300,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (_ringtone!.type != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade400.withValues(
                                alpha: 0.2,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _typeLabel(_ringtone!.type),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Colors.blue.shade300,
                              ),
                            ),
                          ),
                        if (_ringtone!.hasHapticChannels == true)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.purple.shade400.withValues(
                                alpha: 0.2,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.vibration,
                                  size: 12,
                                  color: Colors.purple.shade300,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Haptic',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.purple.shade300,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (_ringtone!.duration != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.shade400.withValues(
                                alpha: 0.2,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _duration(_ringtone!.duration!),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Colors.green.shade300,
                              ),
                            ),
                          ),
                        if (_ringtone!.size != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade400.withValues(
                                alpha: 0.2,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _size(_ringtone!.size!),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Colors.orange.shade300,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                )
              : Text(
                  'Unknown Ringtone',
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade400),
                ),
        ),
        const SizedBox(width: 12),
        IconButton(
          onPressed: _loading ? null : _toggle,
          icon: Icon(
            _playing ? Icons.stop_circle : Icons.play_circle,
            size: 32,
            color: _playing ? Colors.red.shade300 : Colors.blue.shade300,
          ),
          tooltip: _playing ? 'Stop' : 'Play',
        ),
      ],
    ),
  );
}
