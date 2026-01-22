import 'package:flutter_contacts/models/contact/contact.dart';
import 'package:flutter_contacts/models/android/android_data.dart';
import 'package:flutter_contacts/models/properties/phone.dart';
import 'package:flutter_contacts/models/properties/email.dart';
import 'package:flutter_contacts/models/properties/address.dart';
import 'package:flutter_contacts/models/properties/website.dart';
import 'package:flutter_contacts/models/properties/social_media.dart';
import 'package:flutter_contacts/models/properties/event.dart';
import 'package:flutter_contacts/models/properties/relation.dart';
import 'package:flutter_contacts/models/properties/note.dart';
import 'package:flutter_contacts/models/properties/photo.dart';
import 'package:flutter_contacts/models/properties/organization.dart';
import 'package:flutter_contacts/models/properties/name.dart';
import 'dart:typed_data';

/// Helper functions for safely modifying Contact objects.
///
/// These functions create new Contact instances rather than modifying in place,
/// which is safer and follows immutable patterns.
class ContactModifiers {
  ContactModifiers._();

  /// Toggles a phone as primary. If already primary, unset it. Otherwise, set it as primary and clear primary flag from all others.
  static Contact setPhonePrimary(Contact contact, int phoneIndex) {
    if (phoneIndex < 0 || phoneIndex >= contact.phones.length) {
      return contact;
    }
    final targetPhone = contact.phones[phoneIndex];
    final isCurrentlyPrimary = targetPhone.isPrimary == true;
    final updatedPhones = contact.phones.asMap().entries.map((entry) {
      final index = entry.key;
      final phone = entry.value;
      // If toggling off the current primary, create new Phone with null isPrimary.
      // Otherwise, set the target to true and others to null.
      if (index == phoneIndex) {
        if (isCurrentlyPrimary) {
          // Create new Phone with isPrimary explicitly set to null
          return Phone(
            number: phone.number,
            normalizedNumber: phone.normalizedNumber,
            isPrimary: null,
            label: phone.label,
            metadata: phone.metadata,
          );
        } else {
          return phone.copyWith(isPrimary: true);
        }
      } else {
        // Create new Phone with isPrimary explicitly set to null for others
        return Phone(
          number: phone.number,
          normalizedNumber: phone.normalizedNumber,
          isPrimary: null,
          label: phone.label,
          metadata: phone.metadata,
        );
      }
    }).toList();
    return contact.copyWith(phones: updatedPhones);
  }

  /// Toggles an email as primary. If already primary, unset it. Otherwise, set it as primary and clear primary flag from all others.
  static Contact setEmailPrimary(Contact contact, int emailIndex) {
    if (emailIndex < 0 || emailIndex >= contact.emails.length) {
      return contact;
    }
    final targetEmail = contact.emails[emailIndex];
    final isCurrentlyPrimary = targetEmail.isPrimary == true;
    final updatedEmails = contact.emails.asMap().entries.map((entry) {
      final index = entry.key;
      final email = entry.value;
      // If toggling off the current primary, create new Email with null isPrimary.
      // Otherwise, set the target to true and others to null.
      if (index == emailIndex) {
        if (isCurrentlyPrimary) {
          // Create new Email with isPrimary explicitly set to null
          return Email(
            address: email.address,
            isPrimary: null,
            label: email.label,
            metadata: email.metadata,
          );
        } else {
          return email.copyWith(isPrimary: true);
        }
      } else {
        // Create new Email with isPrimary explicitly set to null for others
        return Email(
          address: email.address,
          isPrimary: null,
          label: email.label,
          metadata: email.metadata,
        );
      }
    }).toList();
    return contact.copyWith(emails: updatedEmails);
  }

  /// Adds a phone to the contact.
  static Contact addPhone(Contact contact, Phone phone) {
    return contact.copyWith(phones: [...contact.phones, phone]);
  }

  /// Updates a phone at the given index.
  static Contact updatePhone(Contact contact, int index, Phone phone) {
    if (index < 0 || index >= contact.phones.length) {
      return contact;
    }
    final updatedPhones = List<Phone>.from(contact.phones);
    updatedPhones[index] = phone;
    return contact.copyWith(phones: updatedPhones);
  }

  /// Removes a phone at the given index.
  static Contact removePhone(Contact contact, int index) {
    if (index < 0 || index >= contact.phones.length) {
      return contact;
    }
    final updatedPhones = List<Phone>.from(contact.phones);
    updatedPhones.removeAt(index);
    return contact.copyWith(phones: updatedPhones);
  }

  /// Adds an email to the contact.
  static Contact addEmail(Contact contact, Email email) {
    return contact.copyWith(emails: [...contact.emails, email]);
  }

  /// Updates an email at the given index.
  static Contact updateEmail(Contact contact, int index, Email email) {
    if (index < 0 || index >= contact.emails.length) {
      return contact;
    }
    final updatedEmails = List<Email>.from(contact.emails);
    updatedEmails[index] = email;
    return contact.copyWith(emails: updatedEmails);
  }

  /// Removes an email at the given index.
  static Contact removeEmail(Contact contact, int index) {
    if (index < 0 || index >= contact.emails.length) {
      return contact;
    }
    final updatedEmails = List<Email>.from(contact.emails);
    updatedEmails.removeAt(index);
    return contact.copyWith(emails: updatedEmails);
  }

  /// Adds an address to the contact.
  static Contact addAddress(Contact contact, Address address) {
    return contact.copyWith(addresses: [...contact.addresses, address]);
  }

  /// Updates an address at the given index.
  static Contact updateAddress(Contact contact, int index, Address address) {
    if (index < 0 || index >= contact.addresses.length) {
      return contact;
    }
    final updatedAddresses = List<Address>.from(contact.addresses);
    updatedAddresses[index] = address;
    return contact.copyWith(addresses: updatedAddresses);
  }

  /// Removes an address at the given index.
  static Contact removeAddress(Contact contact, int index) {
    if (index < 0 || index >= contact.addresses.length) {
      return contact;
    }
    final updatedAddresses = List<Address>.from(contact.addresses);
    updatedAddresses.removeAt(index);
    return contact.copyWith(addresses: updatedAddresses);
  }

  /// Adds a website to the contact.
  static Contact addWebsite(Contact contact, Website website) {
    return contact.copyWith(websites: [...contact.websites, website]);
  }

  /// Updates a website at the given index.
  static Contact updateWebsite(Contact contact, int index, Website website) {
    if (index < 0 || index >= contact.websites.length) {
      return contact;
    }
    final updatedWebsites = List<Website>.from(contact.websites);
    updatedWebsites[index] = website;
    return contact.copyWith(websites: updatedWebsites);
  }

  /// Removes a website at the given index.
  static Contact removeWebsite(Contact contact, int index) {
    if (index < 0 || index >= contact.websites.length) {
      return contact;
    }
    final updatedWebsites = List<Website>.from(contact.websites);
    updatedWebsites.removeAt(index);
    return contact.copyWith(websites: updatedWebsites);
  }

  /// Adds a social media to the contact.
  static Contact addSocialMedia(Contact contact, SocialMedia socialMedia) {
    return contact.copyWith(
      socialMedias: [...contact.socialMedias, socialMedia],
    );
  }

  /// Updates a social media at the given index.
  static Contact updateSocialMedia(
    Contact contact,
    int index,
    SocialMedia socialMedia,
  ) {
    if (index < 0 || index >= contact.socialMedias.length) {
      return contact;
    }
    final updatedSocialMedias = List<SocialMedia>.from(contact.socialMedias);
    updatedSocialMedias[index] = socialMedia;
    return contact.copyWith(socialMedias: updatedSocialMedias);
  }

  /// Removes a social media at the given index.
  static Contact removeSocialMedia(Contact contact, int index) {
    if (index < 0 || index >= contact.socialMedias.length) {
      return contact;
    }
    final updatedSocialMedias = List<SocialMedia>.from(contact.socialMedias);
    updatedSocialMedias.removeAt(index);
    return contact.copyWith(socialMedias: updatedSocialMedias);
  }

  /// Adds an event to the contact.
  static Contact addEvent(Contact contact, Event event) {
    return contact.copyWith(events: [...contact.events, event]);
  }

  /// Updates an event at the given index.
  static Contact updateEvent(Contact contact, int index, Event event) {
    if (index < 0 || index >= contact.events.length) {
      return contact;
    }
    final updatedEvents = List<Event>.from(contact.events);
    updatedEvents[index] = event;
    return contact.copyWith(events: updatedEvents);
  }

  /// Removes an event at the given index.
  static Contact removeEvent(Contact contact, int index) {
    if (index < 0 || index >= contact.events.length) {
      return contact;
    }
    final updatedEvents = List<Event>.from(contact.events);
    updatedEvents.removeAt(index);
    return contact.copyWith(events: updatedEvents);
  }

  /// Adds a relation to the contact.
  static Contact addRelation(Contact contact, Relation relation) {
    return contact.copyWith(relations: [...contact.relations, relation]);
  }

  /// Updates a relation at the given index.
  static Contact updateRelation(Contact contact, int index, Relation relation) {
    if (index < 0 || index >= contact.relations.length) {
      return contact;
    }
    final updatedRelations = List<Relation>.from(contact.relations);
    updatedRelations[index] = relation;
    return contact.copyWith(relations: updatedRelations);
  }

  /// Removes a relation at the given index.
  static Contact removeRelation(Contact contact, int index) {
    if (index < 0 || index >= contact.relations.length) {
      return contact;
    }
    final updatedRelations = List<Relation>.from(contact.relations);
    updatedRelations.removeAt(index);
    return contact.copyWith(relations: updatedRelations);
  }

  /// Sets or replaces the contact's photo.
  static Contact setPhoto(Contact contact, Photo photo) {
    return contact.copyWith(photo: photo);
  }

  /// Deletes the contact's photo.
  static Contact deletePhoto(Contact contact) {
    return contact.copyWith(clearPhoto: true);
  }

  /// Replaces the contact's photo with new photo data.
  static Contact replacePhoto(Contact contact, Uint8List photoData) {
    return contact.copyWith(
      photo: Photo(fullSize: photoData, thumbnail: photoData),
    );
  }

  /// Updates the contact's name.
  static Contact updateName(Contact contact, Name? name) {
    return contact.copyWith(name: name);
  }

  /// Updates the contact's organizations.
  static Contact updateOrganizations(
    Contact contact,
    List<Organization> organizations,
  ) {
    return contact.copyWith(organizations: organizations);
  }

  /// Updates the contact's notes.
  static Contact updateNotes(Contact contact, List<Note> notes) {
    return contact.copyWith(notes: notes);
  }

  /// Sets the contact as favorite.
  static Contact setFavorite(Contact contact, bool isFavorite) {
    final androidData = AndroidData(
      isFavorite: isFavorite,
      customRingtone: contact.android?.customRingtone,
      sendToVoicemail: contact.android?.sendToVoicemail,
      lastUpdatedTimestamp: contact.android?.lastUpdatedTimestamp,
      identifiers: contact.android?.identifiers,
      debugData: contact.android?.debugData,
    );
    return contact.copyWith(android: androidData);
  }

  /// Sets the contact's custom ringtone.
  static Contact setCustomRingtone(Contact contact, String? ringtoneUri) {
    final androidData = AndroidData(
      isFavorite: contact.android?.isFavorite,
      customRingtone: ringtoneUri,
      sendToVoicemail: contact.android?.sendToVoicemail,
      lastUpdatedTimestamp: contact.android?.lastUpdatedTimestamp,
      identifiers: contact.android?.identifiers,
      debugData: contact.android?.debugData,
    );
    return contact.copyWith(android: androidData);
  }

  /// Sets whether to send contact to voicemail.
  static Contact setSendToVoicemail(Contact contact, bool sendToVoicemail) {
    final androidData = AndroidData(
      isFavorite: contact.android?.isFavorite,
      customRingtone: contact.android?.customRingtone,
      sendToVoicemail: sendToVoicemail,
      lastUpdatedTimestamp: contact.android?.lastUpdatedTimestamp,
      identifiers: contact.android?.identifiers,
      debugData: contact.android?.debugData,
    );
    return contact.copyWith(android: androidData);
  }

  /// Adds a note to the contact.
  static Contact addNote(Contact contact, Note note) {
    return contact.copyWith(notes: [...contact.notes, note]);
  }
}
