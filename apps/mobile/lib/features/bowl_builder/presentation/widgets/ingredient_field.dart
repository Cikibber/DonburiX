import 'package:flutter/material.dart';

import '../../domain/bowl_models.dart';
import '../../domain/bowl_validation.dart';
import '../../../../core/theme.dart';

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

  /// Null when the customer taps the selected chip again to clear it.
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
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected == null ? Colors.transparent : Palette.ink,
                    border: Border.all(color: Palette.ink, width: 1.5),
                    borderRadius: BorderRadius.circular(6),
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
              Text(
                category.label,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: Space.sm),
              const Text(
                'opsional',
                style: TextStyle(fontSize: 12, color: Palette.inkSoft),
              ),
            ],
          ),
          const SizedBox(height: Space.xs),
          Text(
            category.hint,
            style: const TextStyle(fontSize: 13, color: Palette.inkSoft),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((item) {
              final unavailable = item.availableStock == 0;
              return ChoiceChip(
                key: Key('ingredient-${item.id}'),
                selected: selectedId == item.id,
                label: Text(
                  '${item.name} · ${unavailable ? 'Habis' : formatRupiah(item.price)}',
                ),
                onSelected: enabled && !unavailable
                    ? (picked) {
                        final id = picked ? item.id : null;
                        field.didChange(id);
                        onSelected(id);
                      }
                    : null,
              );
            }).toList(),
          ),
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
}
