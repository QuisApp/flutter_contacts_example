import 'package:flutter/material.dart';

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const EmptyState({super.key, required this.icon, required this.message});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 64, color: Colors.grey.shade600),
        const SizedBox(height: 16),
        Text(
          message,
          style: TextStyle(color: Colors.grey.shade400, fontSize: 16),
        ),
      ],
    ),
  );
}
