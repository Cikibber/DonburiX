import 'package:flutter/material.dart';

import 'theme.dart';

/// Boxed wordmark: "DONBURI X" for customers, "DAPUR" for staff.
class StampLabel extends StatelessWidget {
  const StampLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: Space.sm),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: Palette.ink, width: 2),
      borderRadius: BorderRadius.circular(Space.radiusSm),
    ),
    child: Text(text, style: ticketStyle),
  );
}

/// App bar for pushed screens: square back button and a title.
AppBar backAppBar(Widget title) => AppBar(
  automaticallyImplyLeading: false,
  leadingWidth: Space.page + 48,
  titleSpacing: 12,
  leading: Padding(
    padding: const EdgeInsets.only(left: Space.page),
    child: Center(child: BackButton(style: squareIconStyle)),
  ),
  title: title,
);

class BadgeTone {
  const BadgeTone(this.background, this.foreground, this.border);

  final Color background;
  final Color foreground;
  final Color border;

  static const waiting = BadgeTone(
    Palette.yolkWash,
    Palette.onYolk,
    Palette.yolk,
  );
  static const success = BadgeTone(
    Palette.noriWash,
    Palette.nori,
    Palette.nori,
  );
  static const active = BadgeTone(
    Palette.chiliWash,
    Palette.chili,
    Palette.chili,
  );
  static const neutral = BadgeTone(
    Palette.paperDeep,
    Palette.ink,
    Palette.line,
  );
  static const muted = BadgeTone(
    Palette.paperDeep,
    Palette.chili,
    Palette.line,
  );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, required this.tone, this.icon});

  final String label;
  final BadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 4),
    decoration: BoxDecoration(
      color: tone.background,
      border: Border.all(color: tone.border),
      borderRadius: BorderRadius.circular(Space.radiusSm),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: tone.foreground),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: tone.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

/// 40px rounded tile holding one icon.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.tone, this.semanticLabel});

  final IconData icon;
  final BadgeTone? tone;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: tone?.background ?? Palette.paperDeep,
      border: Border.all(color: tone?.border ?? Palette.line),
      borderRadius: BorderRadius.circular(Space.radiusSm),
    ),
    child: Icon(
      icon,
      size: 20,
      color: tone?.foreground ?? Palette.inkSoft,
      semanticLabel: semanticLabel,
    ),
  );
}

/// Ticket with a perforated tear line between [top] and [bottom].
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.top,
    required this.bottom,
    this.emphasized = false,
  });

  final Widget top;
  final Widget bottom;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final border = emphasized
        ? const BorderSide(color: Palette.ink, width: 2)
        : const BorderSide(color: Palette.line);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.fromBorderSide(border),
        borderRadius: BorderRadius.circular(Space.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.all(Space.md), child: top),
          CustomPaint(
            size: const Size.fromHeight(16),
            painter: _TearLinePainter(border),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.md,
              Space.sm,
              Space.md,
              Space.md,
            ),
            child: bottom,
          ),
        ],
      ),
    );
  }
}

class _TearLinePainter extends CustomPainter {
  const _TearLinePainter(this.border);

  final BorderSide border;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = 8.0;
    final y = size.height / 2;
    final line = Paint()
      ..color = Palette.line
      ..strokeWidth = 1;
    for (var x = Space.md; x < size.width - Space.md; x += 6) {
      canvas.drawLine(Offset(x, y), Offset(x + 3, y), line);
    }
    // Notches cover the card border, then redraw it along the cut.
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final fill = Paint()..color = Palette.paper;
    final edge = Paint()
      ..color = border.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = border.width;
    for (final x in [0.0, size.width]) {
      canvas.drawCircle(Offset(x, y), radius - 1, fill);
      canvas.drawCircle(Offset(x, y), radius - 1, edge);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TearLinePainter old) => old.border != border;
}

/// White bar pinned under the content that holds the one primary action.
class StickyBar extends StatelessWidget {
  const StickyBar({
    super.key,
    required this.action,
    this.label,
    this.value,
    this.notice,
  });

  static const _stackAbove = 1.2;

  final Widget action;
  final String? label;
  final Widget? value;
  final Widget? notice;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Palette.line)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.page,
          vertical: 12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (notice != null) ...[notice!, const SizedBox(height: 12)],
            if (value == null) action else _totalAndAction(context, value!),
          ],
        ),
      ),
    ),
  );

  Widget _totalAndAction(BuildContext context, Widget value) {
    final total = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label ?? '',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: Palette.inkSoft),
        ),
        value,
      ],
    );
    // Side by side, large text would squeeze the button label.
    if (MediaQuery.textScalerOf(context).scale(10) > _stackAbove * 10) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.sm,
        children: [total, action],
      );
    }
    return Row(
      spacing: Space.md,
      children: [
        total,
        Expanded(child: action),
      ],
    );
  }
}

/// Centered card for empty and error states.
class MessageCard extends StatelessWidget {
  const MessageCard({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  final IconData icon;
  final String title;
  final String? description;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(Space.page),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: CircleAvatar(
                  radius: 32,
                  backgroundColor: isError
                      ? Palette.chiliWash
                      : Palette.paperDeep,
                  child: Icon(
                    icon,
                    size: 28,
                    color: isError ? Palette.chili : Palette.inkSoft,
                  ),
                ),
              ),
              const SizedBox(height: Space.md),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (description != null) ...[
                const SizedBox(height: 4),
                Text(
                  description!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Palette.inkSoft),
                ),
              ],
              if (onAction != null) ...[
                const SizedBox(height: Space.md),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
