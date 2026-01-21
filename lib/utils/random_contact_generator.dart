import 'dart:math';
import 'package:flutter_contacts/models/contact/contact.dart';
import 'package:flutter_contacts/models/properties/phone.dart';
import 'package:flutter_contacts/models/properties/email.dart';
import 'package:flutter_contacts/models/properties/address.dart';
import 'package:flutter_contacts/models/properties/name.dart';
import 'package:flutter_contacts/models/properties/organization.dart';
import 'package:flutter_contacts/models/properties/note.dart';
import 'package:flutter_contacts/models/labels/label.dart';
import 'package:flutter_contacts/models/labels/phone_label.dart';
import 'package:flutter_contacts/models/labels/email_label.dart';
import 'package:flutter_contacts/models/labels/address_label.dart';

final _random = Random();

final _firstNames = [
  'James',
  'Mary',
  'John',
  'Patricia',
  'Robert',
  'Jennifer',
  'Michael',
  'Linda',
  'William',
  'Elizabeth',
  'David',
  'Barbara',
  'Richard',
  'Susan',
  'Joseph',
  'Jessica',
  'Thomas',
  'Sarah',
  'Charles',
  'Karen',
  'Christopher',
  'Nancy',
  'Daniel',
  'Lisa',
  'Matthew',
  'Betty',
  'Anthony',
  'Margaret',
  'Mark',
  'Sandra',
  'Donald',
  'Ashley',
  'Steven',
  'Kimberly',
  'Paul',
  'Emily',
  'Andrew',
  'Donna',
  'Joshua',
  'Michelle',
  'Kenneth',
  'Dorothy',
  'Kevin',
  'Carol',
  'Brian',
  'Amanda',
  'George',
  'Melissa',
  'Timothy',
  'Deborah',
  'Ronald',
  'Stephanie',
  'Edward',
  'Rebecca',
  'Jason',
  'Sharon',
  'Jeffrey',
  'Laura',
  'Ryan',
  'Cynthia',
  'Jacob',
  'Kathleen',
  'Gary',
  'Amy',
  'Nicholas',
  'Angela',
  'Eric',
  'Shirley',
  'Jonathan',
  'Anna',
  'Stephen',
  'Brenda',
  'Larry',
  'Pamela',
  'Justin',
  'Emma',
  'Scott',
  'Nicole',
  'Brandon',
  'Helen',
  'Benjamin',
  'Samantha',
  'Samuel',
  'Katherine',
  'Frank',
  'Christine',
  'Gregory',
  'Debra',
  'Raymond',
  'Rachel',
  'Alexander',
  'Carolyn',
  'Patrick',
  'Janet',
  'Jack',
  'Maria',
  'Dennis',
  'Catherine',
  'Jerry',
  'Heather',
  'Tyler',
  'Diane',
  'Aaron',
  'Julie',
  'Jose',
  'Joyce',
  'Adam',
  'Victoria',
  'Nathan',
  'Kelly',
  'Henry',
  'Christina',
  'Douglas',
  'Joan',
  'Zachary',
  'Evelyn',
  'Peter',
  'Lauren',
  'Kyle',
  'Judith',
  'Noah',
  'Megan',
  'Ethan',
  'Cheryl',
  'Jeremy',
  'Andrea',
  'Walter',
  'Hannah',
  'Christian',
  'Jacqueline',
  'Keith',
  'Martha',
  'Roger',
  'Gloria',
  'Terry',
  'Teresa',
  'Gerald',
  'Sara',
  'Harold',
  'Janice',
  'Sean',
  'Marie',
  'Austin',
  'Julia',
  'Carl',
  'Grace',
  'Arthur',
  'Judy',
  'Lawrence',
  'Theresa',
  'Dylan',
  'Madison',
  'Jesse',
  'Beverly',
  'Jordan',
  'Denise',
  'Bryan',
  'Marilyn',
  'Billy',
  'Amber',
  'Joe',
  'Danielle',
  'Bruce',
  'Rose',
  'Gabriel',
  'Brittany',
  'Logan',
  'Diana',
  'Albert',
  'Abigail',
  'Alan',
  'Jane',
  'Juan',
  'Lori',
  'Wayne',
  'Olivia',
  'Roy',
  'Jean',
  'Ralph',
  'Alice',
  'Randy',
  'Kathryn',
  'Eugene',
  'Frances',
  'Vincent',
  'Ann',
  'Russell',
  'Jasmine',
  'Louis',
  'Tiffany',
  'Philip',
  'Brittney',
  'Bobby',
  'Alexis',
  'Johnny',
  'Kayla',
  'Willie',
  'Monica',
  'Willie',
  'Monica',
];

final _lastNames = [
  'Smith',
  'Johnson',
  'Williams',
  'Brown',
  'Jones',
  'Garcia',
  'Miller',
  'Davis',
  'Rodriguez',
  'Martinez',
  'Hernandez',
  'Lopez',
  'Wilson',
  'Anderson',
  'Thomas',
  'Taylor',
  'Moore',
  'Jackson',
  'Martin',
  'Lee',
  'Thompson',
  'White',
  'Harris',
  'Sanchez',
  'Clark',
  'Ramirez',
  'Lewis',
  'Robinson',
  'Walker',
  'Young',
  'Allen',
  'King',
  'Wright',
  'Scott',
  'Torres',
  'Nguyen',
  'Hill',
  'Flores',
  'Green',
  'Adams',
  'Nelson',
  'Baker',
  'Hall',
  'Rivera',
  'Campbell',
  'Mitchell',
  'Carter',
  'Roberts',
  'Gomez',
  'Phillips',
  'Evans',
  'Turner',
  'Diaz',
  'Parker',
  'Cruz',
  'Edwards',
  'Collins',
  'Reyes',
  'Stewart',
  'Morris',
  'Morales',
  'Murphy',
  'Cook',
  'Rogers',
  'Gutierrez',
  'Ortiz',
  'Morgan',
  'Cooper',
  'Peterson',
  'Bailey',
  'Reed',
  'Kelly',
  'Howard',
  'Ramos',
  'Kim',
  'Cox',
  'Ward',
  'Richardson',
  'Watson',
  'Brooks',
  'Chavez',
  'Wood',
  'James',
  'Bennett',
  'Gray',
  'Mendoza',
  'Ruiz',
  'Hughes',
  'Price',
  'Alvarez',
  'Castillo',
  'Sanders',
  'Patel',
  'Myers',
  'Long',
  'Ross',
  'Foster',
  'Jimenez',
  'Powell',
  'Jenkins',
  'Perry',
  'Russell',
  'Sullivan',
  'Bell',
  'Coleman',
  'Butler',
  'Henderson',
  'Barnes',
  'Gonzales',
  'Fisher',
  'Vasquez',
  'Simmons',
  'Romero',
  'Jordan',
  'Patterson',
  'Alexander',
  'Hamilton',
  'Graham',
  'Reynolds',
  'Griffin',
  'Wallace',
  'Moreno',
  'West',
  'Hayes',
  'Bryant',
  'Herrera',
  'Gibson',
  'Ellis',
  'Tran',
  'Medina',
  'Aguilar',
  'Stevens',
  'Murray',
  'Ford',
  'Castro',
  'Marshall',
  'Owens',
  'Harrison',
  'Fernandez',
  'Mcdonald',
  'Woods',
  'Washington',
  'Kennedy',
  'Wells',
  'Vargas',
  'Henry',
  'Chen',
  'Freeman',
  'Webb',
  'Tucker',
  'Guzman',
  'Burns',
  'Crawford',
  'Olson',
  'Simpson',
  'Porter',
  'Hunter',
  'Gordon',
  'Mendez',
  'Silva',
  'Shaw',
  'Snyder',
  'Mason',
  'Dixon',
  'Munoz',
  'Hunt',
  'Hicks',
  'Holmes',
  'Palmer',
  'Wagner',
  'Black',
  'Robertson',
  'Boyd',
  'Rose',
  'Stone',
  'Salazar',
  'Fox',
  'Warren',
  'Mills',
  'Meyer',
  'Rice',
  'Schmidt',
  'Garza',
  'Daniels',
  'Ferguson',
  'Nichols',
  'Stephens',
  'Soto',
  'Weaver',
  'Ryan',
  'Larson',
  'Klein',
  'Frazier',
  'Willis',
  'Banks',
  'Lawson',
  'Willis',
  'Banks',
  'Lawson',
  'Willis',
];

final _prefixes = ['Mr.', 'Mrs.', 'Ms.', 'Dr.', 'Prof.'];
final _suffixes = ['Jr.', 'Sr.', 'II', 'III', 'IV', 'Ph.D.', 'M.D.'];

final _phoneLabels = [
  PhoneLabel.mobile,
  PhoneLabel.home,
  PhoneLabel.work,
  PhoneLabel.other,
];

final _emailLabels = [EmailLabel.home, EmailLabel.work, EmailLabel.other];

final _addressLabels = [
  AddressLabel.home,
  AddressLabel.work,
  AddressLabel.other,
];

final _cities = [
  'New York',
  'Los Angeles',
  'Chicago',
  'Houston',
  'Phoenix',
  'Philadelphia',
  'San Antonio',
  'San Diego',
  'Dallas',
  'San Jose',
  'Austin',
  'Jacksonville',
  'Fort Worth',
  'Columbus',
  'Charlotte',
  'San Francisco',
  'Indianapolis',
  'Seattle',
  'Denver',
  'Washington',
  'Boston',
  'El Paso',
  'Nashville',
  'Detroit',
  'Oklahoma City',
  'Portland',
  'Las Vegas',
  'Memphis',
  'Louisville',
  'Baltimore',
  'Milwaukee',
];

final _states = [
  'CA',
  'TX',
  'FL',
  'NY',
  'PA',
  'IL',
  'OH',
  'GA',
  'NC',
  'MI',
  'NJ',
  'VA',
  'WA',
  'AZ',
  'MA',
  'TN',
  'IN',
  'MO',
  'MD',
  'WI',
];

final _companies = [
  'TechCorp',
  'Global Solutions',
  'Innovation Inc',
  'Digital Systems',
  'Future Works',
  'Smart Solutions',
  'NextGen Corp',
  'Advanced Tech',
  'Modern Industries',
  'Elite Group',
  'Prime Services',
  'Apex Corporation',
  'Summit Industries',
  'Peak Solutions',
  'Vertex Inc',
];

final _jobTitles = [
  'Software Engineer',
  'Product Manager',
  'Designer',
  'Marketing Manager',
  'Sales Representative',
  'Accountant',
  'HR Manager',
  'Operations Manager',
  'Business Analyst',
  'Project Manager',
  'Data Scientist',
  'Consultant',
  'Director',
  'VP of Sales',
  'CEO',
  'CTO',
  'CFO',
];

List<Contact> generateRandomContacts(int count) {
  final contacts = <Contact>[];

  for (int i = 0; i < count; i++) {
    final firstName = _firstNames[_random.nextInt(_firstNames.length)];
    final hasLastName = _random.nextDouble() > 0.1;
    final lastName = hasLastName
        ? _lastNames[_random.nextInt(_lastNames.length)]
        : null;

    final hasPrefix = _random.nextDouble() < 0.15;
    final prefix = hasPrefix
        ? _prefixes[_random.nextInt(_prefixes.length)]
        : null;

    final hasSuffix = _random.nextDouble() < 0.1;
    final suffix = hasSuffix
        ? _suffixes[_random.nextInt(_suffixes.length)]
        : null;

    final name = Name(
      prefix: prefix,
      first: firstName,
      last: lastName,
      suffix: suffix,
    );

    final phones = <Phone>[];
    if (_random.nextDouble() < 0.8) {
      phones.add(_generateRandomPhone());
      if (_random.nextDouble() < 0.3) {
        phones.add(_generateRandomPhone());
      }
    }

    final emails = <Email>[];
    if (_random.nextDouble() < 0.7) {
      emails.add(_generateRandomEmail(firstName, lastName));
      if (_random.nextDouble() < 0.2) {
        emails.add(_generateRandomEmail(firstName, lastName));
      }
    }

    final addresses = <Address>[];
    if (_random.nextDouble() < 0.5) {
      addresses.add(_generateRandomAddress());
    }

    final organizations = <Organization>[];
    if (_random.nextDouble() < 0.6) {
      organizations.add(_generateRandomOrganization());
    }

    final notes = <Note>[];
    if (_random.nextDouble() < 0.3) {
      notes.add(Note(note: _generateRandomNote()));
    }

    contacts.add(
      Contact(
        name: name,
        phones: phones,
        emails: emails,
        addresses: addresses,
        organizations: organizations,
        notes: notes,
      ),
    );
  }

  return contacts;
}

Phone _generateRandomPhone() {
  final areaCode = _random.nextInt(900) + 100;
  final exchange = _random.nextInt(900) + 100;
  final number = _random.nextInt(10000);
  final phoneNumber =
      '($areaCode) $exchange-${number.toString().padLeft(4, '0')}';

  return Phone(
    number: phoneNumber,
    label: Label(_phoneLabels[_random.nextInt(_phoneLabels.length)]),
  );
}

Email _generateRandomEmail(String firstName, String? lastName) {
  final domains = [
    'gmail.com',
    'yahoo.com',
    'outlook.com',
    'company.com',
    'example.com',
  ];
  final domain = domains[_random.nextInt(domains.length)];
  final emailName = lastName != null
      ? '${firstName.toLowerCase()}.${lastName.toLowerCase()}'
      : firstName.toLowerCase();
  final email = '$emailName@$domain';

  return Email(
    address: email,
    label: Label(_emailLabels[_random.nextInt(_emailLabels.length)]),
  );
}

Address _generateRandomAddress() {
  final streetNumber = _random.nextInt(9999) + 1;
  final streetNames = [
    'Main St',
    'Oak Ave',
    'Park Blvd',
    'Elm St',
    'Maple Dr',
    'Cedar Ln',
    'Pine Rd',
    'First St',
    'Second Ave',
    'Washington Blvd',
    'Lincoln Way',
  ];
  final streetName = streetNames[_random.nextInt(streetNames.length)];

  return Address(
    street: '$streetNumber $streetName',
    city: _cities[_random.nextInt(_cities.length)],
    state: _states[_random.nextInt(_states.length)],
    postalCode: '${_random.nextInt(90000) + 10000}',
    country: 'USA',
    label: Label(_addressLabels[_random.nextInt(_addressLabels.length)]),
  );
}

Organization _generateRandomOrganization() {
  return Organization(
    name: _companies[_random.nextInt(_companies.length)],
    jobTitle: _jobTitles[_random.nextInt(_jobTitles.length)],
    departmentName: _random.nextDouble() < 0.5
        ? ['Engineering', 'Sales', 'Marketing', 'HR', 'Finance'][_random
              .nextInt(5)]
        : null,
  );
}

String _generateRandomNote() {
  final noteTemplates = [
    'Met at conference',
    'Friend from college',
    'Business contact',
    'Family friend',
    'Colleague',
    'Neighbor',
    'Recommended by mutual friend',
    'Met through work',
  ];
  return noteTemplates[_random.nextInt(noteTemplates.length)];
}
