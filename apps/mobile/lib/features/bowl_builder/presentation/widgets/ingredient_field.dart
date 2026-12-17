import 'package:flutter/material.dart';

import '../../domain/bowl_models.dart';
import '../../domain/bowl_validation.dart';
import '../../../../core/theme.dart';
import 'ingredient_card.dart';

class IngredientField extends StatelessWidget {
  const IngredientField({
    super.key,
    this.step,
    required this.category,
    required this.ingredients,
    required this.selectedId,
    required this.quantity,
    required this.enabled,
    required this.onSelected,
  });

  /// Position in the 1–4 recipe, shown as a numbered stamp.
  final int? step;
  final IngredientCategory category;
  final List<Ingredient> ingredients;
  final String? selectedId;
  final int quantity;
  final bool enabled;

  /// Null when the customer taps the selected card again to clear it.
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final options = ingredients
        .where((item) => item.category == category)
        .toList();
    final selected = options.where((item) => item.id == selectedId).firstOrNull;
    return FormField<String>(
      key: Key('field-${category.name}'),
      initialValue: selectedId,
      validator: (_) => BowlValidation.ingredient(selected, category, quantity),
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (step != null) ...[
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected == null ? Colors.transparent : Palette.ink,
                    border: Border.all(color: Palette.ink, width: 1.5),
                    borderRadius: BorderRadius.circular(Space.radiusSm),
                  ),
                  child: Text(
                    '$step',
                    style: ticketStyle.copyWith(
                      fontSize: 13,
                      letterSpacing: 0,
                      color: selected == null ? Palette.ink : Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: Space.sm + 2),
              ],
              Expanded(
                child: Text(
                  category.label,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Text(
                'opsional',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Palette.inkSoft),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _cards(options, field),
          if (field.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                field.errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cards(List<Ingredient> options, FormFieldState<String> field) =>
      LayoutBuilder(
        builder: (context, box) {
          const gap = 12.0;
          final columns = box.maxWidth >= 520 ? 3 : 2;
          final width = (box.maxWidth - gap * (columns - 1)) / columns;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final item in options)
                SizedBox(
                  width: width.floorToDouble(),
                  child: IngredientCard(
                    key: Key('ingredient-${item.id}'),
                    item: item,
                    selected: selectedId == item.id,
                    onSelected: enabled && item.availableStock > 0
                        ? (picked) {
                            final id = picked ? item.id : null;
                            field.didChange(id);
                            onSelected(id);
                          }
                        : null,
                  ),
                ),
            ],
          );
        },
      );
}
