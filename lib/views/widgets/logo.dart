import 'package:flutter/material.dart';
import '../../constants.dart';

class SmartStudyLogo extends StatelessWidget {
  const SmartStudyLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: kNavy,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Icon(Icons.school_rounded, color: Colors.white, size: 38),
    );
  }
}