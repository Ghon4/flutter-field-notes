import 'package:flutter/material.dart';

import 'arabic_digits.dart';
import 'directional_arrow.dart';

/// A row whose padding and order come from the reading direction rather than
/// from left and right, with the amount written in the digits of the locale.
class AmountRow extends StatelessWidget {
  const AmountRow({required this.label, required this.amount, super.key});

  final String label;

  /// The amount as the code holds it, in ASCII digits.
  final num amount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
      child: Row(
        children: <Widget>[
          const DirectionalArrow(forward: true),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
          Text(
            toArabicIndic(amount.toStringAsFixed(2)),
            style: const TextStyle(
              fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
