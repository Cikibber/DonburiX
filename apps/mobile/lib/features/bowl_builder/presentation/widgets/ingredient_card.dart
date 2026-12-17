import 'package:flutter/material.dart';

import '../../../../core/focus_ring.dart';
import '../../../../core/theme.dart';
import '../../../../core/widgets.dart';
import '../../domain/bowl_models.dart';
import 'food_photo.dart';

/// Photo card for one ingredient. Selection shows as a thick ink border plus
/// a check mark, never as color alone.
class IngredientCard extends StatelessWidget {
  const IngredientCard({
    super.key,
    required this.item,
    required this.selected,
    required this.onSelected,
  });

  final Ingredient item;
  final bool selected;

  /// Null while the card cannot be tapped (sold out or submitting).
  final ValueChanged<bool>? onSelected;

  @override
  Widget build(BuildContext context) {
    final soldOut = item.availableStock == 0;
    final price = soldOut ? 'Habis' : formatRupiah(item.price);
    final onTap = onSelected == null ? null : () => onSelected!(!selected);
    final radius = BorderRadius.circular(Space.radius);
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: '${item.name}, $price',
      onTap: onTap,
      excludeSemantics: true,
      child: Opacity(
        opacity: soldOut ? 0.55 : 1,
        child: Material(
          color: soldOut ? Palette.paperDeep : Colors.white,
          borderRadius: radius,
          child: FocusRing(
            builder: (onFocus) => InkWell(
              onTap: onTap,
              onFocusChange: onFocus,
              borderRadius: radius,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOut,
                // The border grows from 1 to 2; padding keeps the content still.
                padding: EdgeInsets.all(selected ? 7 : 8),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: selected ? Palette.ink : Palette.line,
                    width: selected ? 2 : 1,
                  ),
                  borderRadius: radius,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(aspectRatio: 1, child: _photo(soldOut)),
                    const SizedBox(height: Space.sm),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        item.name,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 2, 4, 4),
                      child: Text(
                        price,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: soldOut ? Palette.chili : Palette.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _photo(bool soldOut) => Stack(
    fit: StackFit.expand,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(Space.radiusSm),
        child: FoodPhoto.ingredient(item),
      ),
      if (soldOut)
        const Positioned(
          left: Space.sm,
          top: Space.sm,
          child: StatusBadge('Habis', tone: BadgeTone.active),
        ),
      if (selected)
        const Positioned(
          right: Space.sm,
          top: Space.sm,
          child: CircleAvatar(
            radius: 12,
            backgroundColor: Palette.ink,
            child: Icon(Icons.check, size: 16, color: Colors.white),
          ),
        ),
    ],
  );
}
