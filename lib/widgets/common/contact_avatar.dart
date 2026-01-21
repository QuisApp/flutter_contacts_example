import 'dart:typed_data';
import 'package:flutter/material.dart';

class ContactAvatar extends StatelessWidget {
  final String? displayName;
  final Uint8List? thumbnail;
  final double radius;

  const ContactAvatar({
    super.key,
    this.displayName,
    this.thumbnail,
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: Colors.blue.shade400,
    backgroundImage: thumbnail != null ? MemoryImage(thumbnail!) : null,
    child: thumbnail == null
        ? Icon(Icons.person, size: radius, color: Colors.white)
        : null,
  );
}
