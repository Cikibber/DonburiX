import 'package:flutter/material.dart';

import 'theme.dart';

const focusRingKey = Key('focus-ring');

/// Ink outside, white inside: one of the two contrasts with every button and
/// card colour in the app.
Widget _ring(Widget child, double radius) => Stack(
  fit: StackFit.passthrough,
  children: [
    child,
    Positioned.fill(
      key: focusRingKey,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: Palette.ink, width: 3),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(radius - 3),
              ),
            ),
          ),
        ),
      ),
    ),
  ],
);

/// `ButtonStyle.backgroundBuilder` that marks keyboard focus.
Widget focusRingBuilder(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child,
) {
  final content = child ?? const SizedBox.shrink();
  return states.contains(WidgetState.focused)
      ? _ring(content, Space.radius)
      : content;
}

/// Marks keyboard focus on tappable cards, which have no button style.
class FocusRing extends StatefulWidget {
  const FocusRing({super.key, required this.builder});

  /// Give the callback to `InkWell.onFocusChange`.
  final Widget Function(ValueChanged<bool> onFocusChange) builder;

  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final child = widget.builder((value) => setState(() => _focused = value));
    // Same tree shape either way, so gaining focus never rebuilds the InkWell.
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        if (_focused)
          Positioned.fill(child: _ring(const SizedBox.expand(), Space.radius)),
      ],
    );
  }
}
