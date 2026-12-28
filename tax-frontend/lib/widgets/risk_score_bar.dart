import 'package:flutter/material.dart';

import '../utils/theme.dart';

/// Risk from 1 (calm) to 10 (volatile).
class RiskScoreBar extends StatelessWidget {
  const RiskScoreBar({super.key, required this.score});

  final int score;

  Color get zoneColor => score <= 3 ? kGreen : (score <= 6 ? const Color(0xFFE0B04A) : kRed);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 6,
            decoration: BoxDecoration(color: kBorder, borderRadius: BorderRadius.circular(3)),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: (score.clamp(0, 10)) / 10,
              child: Container(
                decoration: BoxDecoration(color: zoneColor, borderRadius: BorderRadius.circular(3)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text('$score/10', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      ],
    );
  }
}
