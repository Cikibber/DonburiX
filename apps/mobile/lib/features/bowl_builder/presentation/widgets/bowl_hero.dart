import 'package:flutter/material.dart';

import '../../../../core/theme.dart';
import '../../domain/bowl_models.dart';
import 'food_photo.dart';

/// The bowl so far, with a kitchen ticket strip listing what is in it.
class BowlHero extends StatelessWidget {
  const BowlHero({super.key, required this.chosen});

  final List<Ingredient> chosen;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(Space.md),
      child: Column(
        spacing: 12,
        children: [
          Container(
            width: 224,
            height: 224,
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Palette.ink,
              shape: BoxShape.circle,
            ),
            child: ClipOval(child: BowlPhoto(chosen)),
          ),
          _ticket(context),
        ],
      ),
    ),
  );

  Widget _ticket(BuildContext context) {
    final mono = ticketStyle.copyWith(fontSize: 12);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.sm,
      ),
      decoration: BoxDecoration(
        color: Palette.paperDeep,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(Space.radiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.xs,
        children: [
          Row(
            children: [
              Expanded(child: Text('TIKET RACIKAN', style: mono)),
              Text(
                '${chosen.length} BAHAN',
                style: mono.copyWith(color: Palette.inkSoft),
              ),
            ],
          ),
          Text(
            chosen.isEmpty
                ? 'Belum ada bahan dipilih'
                : chosen.map((item) => item.name).join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
