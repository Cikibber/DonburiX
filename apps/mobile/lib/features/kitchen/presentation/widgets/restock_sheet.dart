import 'package:flutter/material.dart';

import '../../../../core/theme.dart';
import '../../../bowl_builder/domain/bowl_models.dart';
import '../../../bowl_builder/presentation/widgets/food_photo.dart';

/// Asks how many portions to add. Returns null when dismissed.
///
/// Name, category and price are read-only: the repository only supports
/// restocking, so the sheet does not pretend to edit the rest.
Future<int?> showRestockSheet(BuildContext context, Ingredient item) =>
    showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => _RestockSheet(item: item),
    );

class _RestockSheet extends StatefulWidget {
  const _RestockSheet({required this.item});

  final Ingredient item;

  @override
  State<_RestockSheet> createState() => _RestockSheetState();
}

class _RestockSheetState extends State<_RestockSheet> {
  // Same limits as BowlRepository.restock.
  static const _min = 1;
  static const _max = 100;
  static const _presets = [5, 10, 25];

  int _amount = 10;

  void _set(int amount) => setState(() => _amount = amount.clamp(_min, _max));

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Kelola bahan', style: text.titleLarge),
            const SizedBox(height: Space.md),
            Row(
              spacing: Space.md,
              children: [
                SizedBox.square(
                  dimension: 80,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(Space.radiusSm),
                    child: FoodPhoto.ingredient(item),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(item.name, style: text.titleMedium),
                      Text(
                        '${item.category.label} · ${formatRupiah(item.price)}',
                        style: const TextStyle(color: Palette.inkSoft),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.md),
            _amountPanel(text),
            const SizedBox(height: Space.lg),
            FilledButton(
              key: const Key('restock-save'),
              onPressed: () => Navigator.of(context).pop(_amount),
              child: const Text('Simpan Perubahan'),
            ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: Palette.inkSoft,
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Batal'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _amountPanel(TextTheme text) {
    final stock = widget.item.availableStock;
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: Palette.paperDeep,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(Space.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              Expanded(child: Text('Tambah stok', style: text.labelMedium)),
              Text(
                '$stock menjadi ${stock + _amount} porsi',
                key: const Key('restock-preview'),
                style: text.labelMedium?.copyWith(color: Palette.nori),
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    key: const Key('restock-decrease'),
                    tooltip: 'Kurangi',
                    style: squareIconStyle,
                    onPressed: _amount > _min ? () => _set(_amount - 1) : null,
                    icon: const Icon(Icons.remove),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '$_amount',
                      textAlign: TextAlign.center,
                      style: ticketStyle,
                    ),
                  ),
                  IconButton(
                    key: const Key('restock-increase'),
                    tooltip: 'Tambah',
                    style: squareIconStyle,
                    onPressed: _amount < _max ? () => _set(_amount + 1) : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [for (final preset in _presets) _preset(preset)],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _preset(int value) {
    final selected = value == _amount;
    return Semantics(
      selected: selected,
      child: IconButton(
        key: Key('restock-preset-$value'),
        style: squareIconStyle.copyWith(
          backgroundColor: WidgetStatePropertyAll(
            selected ? Palette.ink : Colors.white,
          ),
        ),
        onPressed: () => _set(value),
        icon: Text(
          '+$value',
          style: ticketStyle.copyWith(
            letterSpacing: 0,
            color: selected ? Colors.white : Palette.ink,
          ),
        ),
      ),
    );
  }
}
