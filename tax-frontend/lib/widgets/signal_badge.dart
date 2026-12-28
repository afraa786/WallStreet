import 'package:flutter/material.dart';

import '../utils/theme.dart';

/// BUY / HOLD / SELL with its strength, in the app's green, grey and red.
class SignalBadge extends StatelessWidget {
  const SignalBadge({super.key, required this.signal, this.strength = ''});

  final String signal;
  final String strength;

  Color get color => signal == 'BUY' ? kGreen : (signal == 'SELL' ? kRed : kGray1);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color),
      ),
      child: Text(
        strength.isEmpty ? signal : '$signal · $strength',
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1),
      ),
    );
  }
}
