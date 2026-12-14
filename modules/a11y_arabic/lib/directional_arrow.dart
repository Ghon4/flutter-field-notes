import 'package:flutter/material.dart';

/// An arrow that points the way the reading order goes.
///
/// "Next" is right in a left-to-right layout and left in a right-to-left one.
/// Naming the direction instead of the glyph is what stops a screen from
/// telling an Arabic reader to go backwards.
class DirectionalArrow extends StatelessWidget {
  const DirectionalArrow({this.forward = true, this.size = 24, super.key});

  /// True for the arrow that means next, false for the one that means back.
  final bool forward;

  final double size;

  @override
  Widget build(BuildContext context) {
    final leftToRight = Directionality.of(context) == TextDirection.ltr;
    final pointsRight = forward == leftToRight;
    return Icon(
      pointsRight ? Icons.arrow_forward : Icons.arrow_back,
      size: size,
    );
  }
}
