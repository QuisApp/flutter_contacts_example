import 'package:flutter/material.dart';
import '../screens/contacts_list_screen.dart';
import 'theme.dart';

class ContactsApp extends StatelessWidget {
  const ContactsApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Contacts',
    debugShowCheckedModeBanner: false,
    theme: darkTheme,
    home: const ContactsListScreen(),
  );
}
