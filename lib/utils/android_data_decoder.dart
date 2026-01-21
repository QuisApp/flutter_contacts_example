class AndroidDataDecoder {
  static const Map<String, Map<int, String>> _columnMappings = {
    'vnd.android.cursor.item/phone_v2': {1: 'NUMBER', 2: 'TYPE', 3: 'LABEL'},
    'vnd.android.cursor.item/email_v2': {1: 'ADDRESS', 2: 'TYPE', 3: 'LABEL'},
    'vnd.android.cursor.item/postal-address_v2': {
      1: 'FORMATTED_ADDRESS',
      2: 'TYPE',
      3: 'LABEL',
      4: 'STREET',
      5: 'POBOX',
      6: 'NEIGHBORHOOD',
      7: 'CITY',
      8: 'REGION',
      9: 'POSTCODE',
      10: 'COUNTRY',
    },
    'vnd.android.cursor.item/organization': {
      1: 'COMPANY',
      2: 'TYPE',
      3: 'LABEL',
      4: 'TITLE',
      5: 'DEPARTMENT',
      6: 'JOB_DESCRIPTION',
      7: 'SYMBOL',
      8: 'PHONETIC_NAME',
      9: 'OFFICE_LOCATION',
    },
    'vnd.android.cursor.item/website': {1: 'URL', 2: 'TYPE', 3: 'LABEL'},
    'vnd.android.cursor.item/im': {
      1: 'DATA',
      2: 'TYPE',
      3: 'LABEL',
      5: 'PROTOCOL',
      6: 'CUSTOM_PROTOCOL',
    },
    'vnd.android.cursor.item/contact_event': {
      1: 'START_DATE',
      2: 'TYPE',
      3: 'LABEL',
    },
    'vnd.android.cursor.item/relation': {1: 'NAME', 2: 'TYPE', 3: 'LABEL'},
    'vnd.android.cursor.item/note': {1: 'NOTE'},
    'vnd.android.cursor.item/name': {
      1: 'DISPLAY_NAME',
      2: 'GIVEN_NAME',
      3: 'FAMILY_NAME',
      4: 'PREFIX',
      5: 'MIDDLE_NAME',
      6: 'SUFFIX',
      7: 'PHONETIC_GIVEN_NAME',
      8: 'PHONETIC_MIDDLE_NAME',
      9: 'PHONETIC_FAMILY_NAME',
    },
    'vnd.android.cursor.item/nickname': {1: 'NAME', 2: 'TYPE', 3: 'LABEL'},
    'vnd.android.cursor.item/photo': {15: 'PHOTO'},
  };

  static const Map<String, Map<int, String>> _typeMappings = {
    'vnd.android.cursor.item/phone_v2': {
      1: 'HOME',
      2: 'MOBILE',
      3: 'WORK',
      4: 'FAX_WORK',
      5: 'FAX_HOME',
      6: 'PAGER',
      7: 'OTHER',
      8: 'CALLBACK',
      9: 'CAR',
      10: 'COMPANY_MAIN',
      11: 'ISDN',
      12: 'MAIN',
      13: 'OTHER_FAX',
      14: 'RADIO',
      15: 'TELEX',
      16: 'TTY_TDD',
      17: 'WORK_MOBILE',
      18: 'WORK_PAGER',
      19: 'ASSISTANT',
      20: 'MMS',
    },
    'vnd.android.cursor.item/email_v2': {
      1: 'HOME',
      2: 'WORK',
      3: 'OTHER',
      4: 'MOBILE',
    },
    'vnd.android.cursor.item/postal-address_v2': {
      1: 'HOME',
      2: 'WORK',
      3: 'OTHER',
    },
    'vnd.android.cursor.item/organization': {1: 'WORK', 2: 'OTHER'},
    'vnd.android.cursor.item/website': {
      1: 'HOMEPAGE',
      2: 'BLOG',
      3: 'PROFILE',
      4: 'HOME',
      5: 'WORK',
      6: 'FTP',
      7: 'OTHER',
    },
    'vnd.android.cursor.item/im': {
      1: 'HOME',
      2: 'WORK',
      3: 'OTHER',
      4: 'MOBILE',
      5: 'CUSTOM',
    },
    'vnd.android.cursor.item/contact_event': {
      1: 'ANNIVERSARY',
      2: 'OTHER',
      3: 'BIRTHDAY',
    },
    'vnd.android.cursor.item/relation': {
      0: 'CUSTOM',
      1: 'ASSISTANT',
      2: 'BROTHER',
      3: 'CHILD',
      4: 'DOMESTIC_PARTNER',
      5: 'FATHER',
      6: 'FRIEND',
      7: 'MANAGER',
      8: 'MOTHER',
      9: 'PARENT',
      10: 'PARTNER',
      11: 'REFERRED_BY',
      12: 'RELATIVE',
      13: 'SISTER',
      14: 'SPOUSE',
    },
    'vnd.android.cursor.item/nickname': {
      1: 'DEFAULT',
      2: 'INITIALS',
      3: 'MAIDEN_NAME',
      4: 'SHORT_NAME',
      5: 'OTHER_NAME',
    },
  };

  static String? getColumnName(String mimetype, int dataIndex) {
    return _columnMappings[mimetype]?[dataIndex];
  }

  static String? getTypeName(String mimetype, int typeValue) {
    return _typeMappings[mimetype]?[typeValue];
  }

  static DecodedDataValue decodeValue(
    String mimetype,
    int dataIndex,
    dynamic value,
  ) {
    final columnName = getColumnName(mimetype, dataIndex);

    String? typeName;

    if (columnName == 'TYPE' || dataIndex == 2) {
      int? intValue;
      if (value is int) {
        intValue = value;
      } else if (value is String) {
        intValue = int.tryParse(value);
      }

      if (intValue != null) {
        typeName = getTypeName(mimetype, intValue);
      }
    } else if (mimetype == 'vnd.android.cursor.item/im' && dataIndex == 5) {
      int? intValue;
      if (value is int) {
        intValue = value;
      } else if (value is String) {
        intValue = int.tryParse(value);
      }

      if (intValue != null) {
        const protocolMap = {
          0: 'CUSTOM',
          1: 'AIM',
          2: 'MSN',
          3: 'YAHOO',
          4: 'SKYPE',
          5: 'QQ',
          6: 'GOOGLE_TALK',
          7: 'ICQ',
          8: 'JABBER',
        };
        typeName = protocolMap[intValue];
      }
    }

    return DecodedDataValue(
      columnName: columnName,
      typeName: typeName,
      rawValue: value,
    );
  }
}

class DecodedDataValue {
  final String? columnName;
  final String? typeName;
  final dynamic rawValue;

  DecodedDataValue({this.columnName, this.typeName, required this.rawValue});

  String formatKey(String originalKey) {
    if (columnName == null) {
      return originalKey;
    }
    return '$originalKey <$columnName>';
  }

  String? formatValue() {
    if (typeName != null) {
      if (rawValue is int) {
        return '$rawValue <$typeName>';
      } else if (rawValue is String) {
        return '$rawValue <$typeName>';
      }
    }
    return null;
  }
}
