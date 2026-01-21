import 'dart:typed_data';
import 'package:flutter_contacts/models/properties/name.dart';
import 'package:flutter_contacts/models/properties/organization.dart';
import 'package:flutter_contacts/models/properties/note.dart';
import 'package:flutter_contacts/models/properties/photo.dart';
import 'package:flutter/material.dart';

class ContactFormHelpers {
  static void populateNameControllers(
    Map<String, TextEditingController> controllers,
    Name? name,
  ) {
    if (name == null) return;
    controllers['prefix']!.text = name.prefix ?? '';
    controllers['given']!.text = name.first ?? '';
    controllers['middle']!.text = name.middle ?? '';
    controllers['family']!.text = name.last ?? '';
    controllers['suffix']!.text = name.suffix ?? '';
    controllers['nickname']!.text = name.nickname ?? '';
    controllers['previous']!.text = name.previousFamilyName ?? '';
    controllers['phoneticGiven']!.text = name.phoneticFirst ?? '';
    controllers['phoneticMiddle']!.text = name.phoneticMiddle ?? '';
    controllers['phoneticFamily']!.text = name.phoneticLast ?? '';
  }

  static void populateOrgControllers(
    Map<String, TextEditingController> controllers,
    List<Organization> organizations,
  ) {
    if (organizations.isEmpty) return;
    final org = organizations.first;
    controllers['company']!.text = org.name ?? '';
    controllers['title']!.text = org.jobTitle ?? '';
    controllers['department']!.text = org.departmentName ?? '';
    controllers['phonetic']!.text = org.phoneticName ?? '';
    controllers['jobDesc']!.text = org.jobDescription ?? '';
    controllers['symbol']!.text = org.symbol ?? '';
    controllers['office']!.text = org.officeLocation ?? '';
  }

  static bool shouldExpandNameSection(
    Map<String, TextEditingController> controllers,
  ) {
    return controllers['prefix']!.text.isNotEmpty ||
        controllers['middle']!.text.isNotEmpty ||
        controllers['suffix']!.text.isNotEmpty ||
        controllers['nickname']!.text.isNotEmpty ||
        controllers['previous']!.text.isNotEmpty ||
        controllers['phoneticGiven']!.text.isNotEmpty ||
        controllers['phoneticMiddle']!.text.isNotEmpty ||
        controllers['phoneticFamily']!.text.isNotEmpty;
  }

  static bool shouldExpandOrgSection(
    Map<String, TextEditingController> controllers,
  ) {
    return controllers['department']!.text.isNotEmpty ||
        controllers['phonetic']!.text.isNotEmpty ||
        controllers['jobDesc']!.text.isNotEmpty ||
        controllers['symbol']!.text.isNotEmpty ||
        controllers['office']!.text.isNotEmpty;
  }

  static Name buildNameFromControllers(
    Map<String, TextEditingController> controllers,
  ) {
    return Name(
      prefix: _getTextOrNull(controllers['prefix']),
      first: _getTextOrNull(controllers['given']),
      middle: _getTextOrNull(controllers['middle']),
      last: _getTextOrNull(controllers['family']),
      suffix: _getTextOrNull(controllers['suffix']),
      nickname: _getTextOrNull(controllers['nickname']),
      previousFamilyName: _getTextOrNull(controllers['previous']),
      phoneticFirst: _getTextOrNull(controllers['phoneticGiven']),
      phoneticMiddle: _getTextOrNull(controllers['phoneticMiddle']),
      phoneticLast: _getTextOrNull(controllers['phoneticFamily']),
    );
  }

  static List<Organization> buildOrganizationsFromControllers(
    Map<String, TextEditingController> controllers,
    List<Organization> existingOrgs,
  ) {
    if (!controllers.values.any((c) => c.text.isNotEmpty)) {
      return List.from(existingOrgs);
    }

    if (existingOrgs.isEmpty) {
      return [
        Organization(
          name: _getTextOrNull(controllers['company']),
          jobTitle: _getTextOrNull(controllers['title']),
          departmentName: _getTextOrNull(controllers['department']),
          phoneticName: _getTextOrNull(controllers['phonetic']),
          jobDescription: _getTextOrNull(controllers['jobDesc']),
          symbol: _getTextOrNull(controllers['symbol']),
          officeLocation: _getTextOrNull(controllers['office']),
        ),
      ];
    }

    return [
      existingOrgs.first.copyWith(
        name: _getTextOrNull(controllers['company']),
        jobTitle: _getTextOrNull(controllers['title']),
        departmentName: _getTextOrNull(controllers['department']),
        phoneticName: _getTextOrNull(controllers['phonetic']),
        jobDescription: _getTextOrNull(controllers['jobDesc']),
        symbol: _getTextOrNull(controllers['symbol']),
        officeLocation: _getTextOrNull(controllers['office']),
      ),
    ];
  }

  static List<Note> buildNotesFromController(TextEditingController controller) {
    return controller.text.isNotEmpty
        ? [Note(note: controller.text)]
        : <Note>[];
  }

  static Photo? buildPhotoFromData(Uint8List? photoData) {
    return photoData != null
        ? Photo(fullSize: photoData, thumbnail: photoData)
        : null;
  }

  static String? _getTextOrNull(TextEditingController? controller) {
    if (controller == null || controller.text.isEmpty) return null;
    return controller.text;
  }
}
