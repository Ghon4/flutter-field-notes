import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'arabic_digits.dart';

/// A field that takes an amount in whatever digits the keyboard produced and
/// hands back a number.
///
/// The field keeps what the user typed on screen, because rewriting their
/// digits under the cursor is how a form loses a user's trust. The conversion
/// happens at the edge, once, in [onChanged].
class AmountField extends StatelessWidget {
  const AmountField({
    required this.controller,
    required this.onChanged,
    this.label = 'Amount',
    super.key,
  });

  final TextEditingController controller;

  /// The number in the field, or null when what is in it is not a number.
  final ValueChanged<num?> onChanged;

  final String label;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      textDirection: TextDirection.rtl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩۰-۹٫٬., ]')),
      ],
      onChanged: (raw) => onChanged(parseNumber(raw)),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
