import 'package:flutter/material.dart';

class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: Color(0xFFCCC8C0), thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('ou', style: TextStyle(color: Colors.grey[500], fontSize: 14)),
        ),
        const Expanded(child: Divider(color: Color(0xFFCCC8C0), thickness: 1)),
      ],
    );
  }
}