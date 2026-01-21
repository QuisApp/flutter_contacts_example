import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_contacts/models/contact/contact_properties.dart';
import '../../utils/android_data_decoder.dart';
import '../../utils/ui_helpers.dart';

class AllDataDebugView extends StatefulWidget {
  final Contact contact;

  const AllDataDebugView({super.key, required this.contact});

  @override
  State<AllDataDebugView> createState() => _AllDataDebugViewState();
}

class _AllDataDebugViewState extends State<AllDataDebugView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Contact _contact;

  StreamSubscription<List<ContactChange>>? _onChangeEventsSubscription;
  bool _onChangeEventsSubscriptionCancelled = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _contact = widget.contact;
    _setupContactChangeListener();
  }

  void _setupContactChangeListener() {
    _onChangeEventsSubscription = FlutterContacts.onContactChange.listen((
      events,
    ) {
      for (final event in events) {
        if (event.contactId != _contact.id) {
          continue;
        }

        switch (event.type) {
          case ContactChangeType.removed:
            if (mounted) {
              final navigator = Navigator.of(context);
              navigator.popUntil((route) => route.isFirst);
            }
            break;
          case ContactChangeType.updated:
          case ContactChangeType.added:
            _refreshContact();
            break;
        }
      }
    });
  }

  Future<void> _refreshContact() async {
    if (!mounted || _contact.id == null) return;

    try {
      final allWithDebugData = {
        ...ContactProperties.all,
        ContactProperty.debugData,
      };
      final updatedContact = await FlutterContacts.get(
        _contact.id!,
        properties: allWithDebugData,
      );

      if (updatedContact != null && mounted) {
        setState(() {
          _contact = updatedContact;
        });
      }
    } catch (e) {
      Log.error('Error refreshing contact: $e');
    }
  }

  @override
  void dispose() {
    if (!_onChangeEventsSubscriptionCancelled) {
      try {
        _onChangeEventsSubscription?.cancel();
        _onChangeEventsSubscriptionCancelled = true;
      } catch (e) {
        // Ignore errors when cancelling subscription (stream may already be cancelled)
        _onChangeEventsSubscriptionCancelled = true;
      }
    }
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Contact JSON'),
            Tab(text: 'Database Data'),
          ],
        ),
      ),
      body: Container(
        color: Colors.grey.shade900,
        child: TabBarView(
          controller: _tabController,
          children: [_buildContactJsonTab(), _buildDatabaseDataTab()],
        ),
      ),
    );
  }

  Widget _buildContactJsonTab() {
    final contactJson = _contact.toJson();
    contactJson.remove('debugData');
    final ellidedJson = _ellideLongValues(contactJson);
    final jsonString = _formatJson(ellidedJson);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: SelectableText.rich(
        _buildColoredJson(jsonString),
        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
      ),
    );
  }

  Widget _buildDatabaseDataTab() {
    if (_contact.debugData == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'No debug data available.\n\nDebug data is only available on Android and when explicitly requested.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ),
      );
    }

    final decodedDebugData = _decodeDebugData(_contact.debugData!);
    final ellidedDebugData = _ellideLongValues(decodedDebugData);
    final jsonString = _formatJson(ellidedDebugData);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: SelectableText.rich(
        _buildColoredJson(jsonString),
        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
      ),
    );
  }

  dynamic _decodeDebugData(dynamic data, [String? parentMimetype]) {
    if (data is Map) {
      final result = <String, dynamic>{};
      String? mimetype = parentMimetype;

      for (final entry in data.entries) {
        final keyStr = entry.key.toString();

        if (_isMimetype(keyStr)) {
          mimetype = keyStr;
        } else if (keyStr.toLowerCase() == 'mimetype' &&
            entry.value is String) {
          mimetype = entry.value as String;
        }
      }

      for (final entry in data.entries) {
        final key = entry.key.toString();
        final value = entry.value;

        if (_isMimetype(key) && value is List) {
          result[key] = value.map((item) {
            if (item is Map) {
              return _decodeDebugData(item, key);
            }
            return item;
          }).toList();
        } else if (RegExp(r'^data(\d+)$', caseSensitive: false).hasMatch(key)) {
          if (mimetype != null) {
            final dataMatch = RegExp(
              r'^data(\d+)$',
              caseSensitive: false,
            ).firstMatch(key);
            if (dataMatch == null) {
              result[key] = value;
              continue;
            }
            final dataIndex = int.parse(dataMatch.group(1)!);
            final decoded = AndroidDataDecoder.decodeValue(
              mimetype,
              dataIndex,
              value,
            );
            final newKey = decoded.formatKey(key);
            final formattedValue = decoded.formatValue();
            result[newKey] = formattedValue ?? value;
          } else {
            result[key] = value;
          }
        } else {
          if (value is Map) {
            result[key] = _decodeDebugData(value, mimetype);
          } else if (value is List) {
            result[key] = value.map((item) {
              if (item is Map) {
                return _decodeDebugData(item, mimetype);
              }
              return item;
            }).toList();
          } else {
            result[key] = value;
          }
        }
      }

      return result;
    } else if (data is List) {
      return data.map((item) {
        if (item is Map) {
          return _decodeDebugData(item, parentMimetype);
        }
        return item;
      }).toList();
    }

    return data;
  }

  bool _isMimetype(String key) {
    return key.startsWith('vnd.android.cursor.item/') ||
        key.startsWith('vnd.android.cursor.dir/');
  }

  String _formatBytes(int bytes) {
    const kb = 1024.0;
    const mb = kb * 1024;
    const gb = mb * 1024;

    if (bytes < kb) {
      return '$bytes B';
    } else if (bytes < mb) {
      return '${(bytes / kb).toStringAsFixed(1)} KB';
    } else if (bytes < gb) {
      return '${(bytes / mb).toStringAsFixed(1)} MB';
    } else {
      return '${(bytes / gb).toStringAsFixed(1)} GB';
    }
  }

  dynamic _ellideLongValues(dynamic value, {int maxLength = 100}) {
    if (value is Map) {
      final result = <String, dynamic>{};
      for (final entry in value.entries) {
        if (entry.key == 'photo' && entry.value is Map) {
          final photoMap = entry.value as Map;
          final photoResult = <String, dynamic>{};
          for (final photoEntry in photoMap.entries) {
            if (photoEntry.key == 'thumbnail' || photoEntry.key == 'fullSize') {
              if (photoEntry.value is String) {
                final base64 = photoEntry.value as String;
                final bytes = (base64.length * 3 / 4).round();
                final sizeStr = _formatBytes(bytes);
                final preview = base64.length > maxLength
                    ? base64.substring(0, maxLength)
                    : base64;
                photoResult[photoEntry.key] = '[BLOB, $sizeStr] $preview[...]';
              } else {
                photoResult[photoEntry.key] = _ellideLongValues(
                  photoEntry.value,
                  maxLength: maxLength,
                );
              }
            } else {
              photoResult[photoEntry.key] = _ellideLongValues(
                photoEntry.value,
                maxLength: maxLength,
              );
            }
          }
          result[entry.key] = photoResult;
        } else {
          result[entry.key] = _ellideLongValues(
            entry.value,
            maxLength: maxLength,
          );
        }
      }
      return result;
    } else if (value is List) {
      return value
          .map((item) => _ellideLongValues(item, maxLength: maxLength))
          .toList();
    } else if (value is String) {
      if (value.length > maxLength) {
        return '${value.substring(0, maxLength)}[...]';
      }
      return value;
    } else if (value is TypedData) {
      final sizeStr = _formatBytes(value.lengthInBytes);
      return '[BLOB, $sizeStr] [...]';
    } else if (value is List<int>) {
      final sizeStr = _formatBytes(value.length);
      return '[BLOB, $sizeStr] [...]';
    }
    return value;
  }

  String _formatJson(Map<String, dynamic> json) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(json);
  }

  TextSpan _buildColoredJson(String jsonString) {
    final spans = <TextSpan>[];
    final buffer = StringBuffer();
    var inString = false;
    var escapeNext = false;

    for (var i = 0; i < jsonString.length; i++) {
      final char = jsonString[i];

      if (escapeNext) {
        buffer.write(char);
        escapeNext = false;
        continue;
      }

      if (char == '\\' && inString) {
        escapeNext = true;
        buffer.write(char);
        continue;
      }

      if (char == '"' && !escapeNext) {
        if (inString) {
          buffer.write(char);
          final stringContent = buffer.toString();
          var j = i + 1;
          while (j < jsonString.length &&
              (jsonString[j] == ' ' ||
                  jsonString[j] == '\t' ||
                  jsonString[j] == '\n' ||
                  jsonString[j] == '\r')) {
            j++;
          }
          final isKeyValue = j < jsonString.length && jsonString[j] == ':';

          final isBlob = stringContent.contains('[BLOB]');
          final isEllipsis = stringContent.contains('[...]');

          Color textColor;
          if (isKeyValue) {
            textColor = const Color(0xFF61AFEF);
          } else if (isBlob) {
            textColor = const Color(0xFF56B6C2);
          } else if (isEllipsis) {
            textColor = const Color(0xFFE5C07B);
          } else {
            textColor = const Color(0xFF98C379);
          }

          spans.add(
            TextSpan(
              text: stringContent,
              style: TextStyle(color: textColor),
            ),
          );
          buffer.clear();
          inString = false;
        } else {
          if (buffer.isNotEmpty) {
            spans.add(_styleNonString(buffer.toString()));
            buffer.clear();
          }
          inString = true;
          buffer.write(char);
        }
        continue;
      }

      if (inString) {
        buffer.write(char);
      } else {
        if (char == '{' || char == '}') {
          if (buffer.isNotEmpty) {
            spans.add(_styleNonString(buffer.toString()));
            buffer.clear();
          }
          spans.add(
            TextSpan(
              text: char,
              style: const TextStyle(color: Colors.white),
            ),
          );
        } else if (char == '[' || char == ']') {
          if (buffer.isNotEmpty) {
            spans.add(_styleNonString(buffer.toString()));
            buffer.clear();
          }
          spans.add(
            TextSpan(
              text: char,
              style: const TextStyle(color: Colors.white),
            ),
          );
        } else if (char == ':' || char == ',') {
          if (buffer.isNotEmpty) {
            spans.add(_styleNonString(buffer.toString()));
            buffer.clear();
          }
          spans.add(
            TextSpan(
              text: char,
              style: TextStyle(color: Colors.grey.shade400),
            ),
          );
        } else {
          buffer.write(char);
        }
      }
    }

    if (buffer.isNotEmpty) {
      spans.add(_styleNonString(buffer.toString()));
    }

    return TextSpan(children: spans);
  }

  TextSpan _styleNonString(String text) {
    if (text.trim().isEmpty) {
      return TextSpan(
        text: text,
        style: const TextStyle(color: Colors.white),
      );
    }

    final trimmed = text.trim();

    if (trimmed == 'true' || trimmed == 'false') {
      return TextSpan(
        text: text,
        style: const TextStyle(color: Color(0xFFC678DD)),
      );
    }

    if (trimmed == 'null') {
      return TextSpan(
        text: text,
        style: const TextStyle(color: Color(0xFFE06C75)),
      );
    }

    if (RegExp(r'^-?\d+\.?\d*([eE][+-]?\d+)?$').hasMatch(trimmed)) {
      return TextSpan(
        text: text,
        style: const TextStyle(color: Color(0xFFD19A66)),
      );
    }

    return TextSpan(
      text: text,
      style: const TextStyle(color: Colors.white),
    );
  }
}
