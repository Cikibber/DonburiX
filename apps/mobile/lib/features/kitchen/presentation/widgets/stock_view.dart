import 'package:flutter/material.dart';

import '../../../../core/focus_ring.dart';
import '../../../../core/theme.dart';
import '../../../../core/widgets.dart';
import '../../../bowl_builder/domain/bowl_models.dart';
import 'restock_sheet.dart';

const _lowStock = 5;
const _quickRestock = 5;

/// Stock per category, with sold-out and low items first.
class StockView extends StatelessWidget {
  const StockView({
    super.key,
    required this.ingredients,
    required this.onRestock,
  });

  final List<Ingredient> ingredients;
  final void Function(Ingredient item, int amount) onRestock;

  @override
  Widget build(BuildContext context) {
    final low = ingredients.where((i) => i.availableStock <= _lowStock).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Space.page,
        Space.sm,
        Space.page,
        Space.lg,
      ),
      children: [
        if (low > 0) _LowStockAlert(count: low),
        for (final category in IngredientCategory.values)
          ..._group(context, category),
      ],
    );
  }

  List<Widget> _group(BuildContext context, IngredientCategory category) {
    final items = ingredients.where((i) => i.category == category).toList();
    if (items.isEmpty) return const [];
    final needsStock = items.where((i) => i.availableStock <= _lowStock);
    final ordered = [
      ...needsStock.toList()
        ..sort((a, b) => a.availableStock.compareTo(b.availableStock)),
      ...items.where((i) => i.availableStock > _lowStock),
    ];
    return [
      Padding(
        padding: const EdgeInsets.only(top: Space.md, bottom: Space.sm),
        child: Text(
          category.label,
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (final (index, item) in ordered.indexed) ...[
              if (index > 0) const Divider(),
              _StockRow(item: item, onRestock: onRestock),
            ],
          ],
        ),
      ),
    ];
  }
}

class _LowStockAlert extends StatelessWidget {
  const _LowStockAlert({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: Palette.chili, width: 2),
      borderRadius: BorderRadius.circular(Space.radius),
    ),
    child: Row(
      spacing: 12,
      children: [
        const Icon(Icons.warning_amber_rounded, color: Palette.chili),
        Expanded(
          child: Text(
            '$count bahan perlu diisi',
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(color: Palette.chili),
          ),
        ),
      ],
    ),
  );
}

class _StockRow extends StatelessWidget {
  const _StockRow({required this.item, required this.onRestock});

  final Ingredient item;
  final void Function(Ingredient item, int amount) onRestock;

  Future<void> _openSheet(BuildContext context) async {
    final amount = await showRestockSheet(context, item);
    if (amount != null) onRestock(item, amount);
  }

  @override
  Widget build(BuildContext context) => FocusRing(
    builder: (onFocus) => InkWell(
      key: Key('kds-stock-${item.id}'),
      onTap: () => _openSheet(context),
      onFocusChange: onFocus,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  Text(
                    formatRupiah(item.price),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Palette.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
            _level(context),
            IconButton(
              key: Key('kds-restock-${item.id}'),
              tooltip: 'Tambah $_quickRestock porsi ${item.name}',
              style: squareIconStyle.copyWith(
                backgroundColor: const WidgetStatePropertyAll(
                  Palette.paperDeep,
                ),
              ),
              onPressed: () => onRestock(item, _quickRestock),
              icon: Text(
                '+$_quickRestock',
                style: ticketStyle.copyWith(letterSpacing: 0),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _level(BuildContext context) {
    if (item.availableStock == 0) {
      return const StatusBadge('Habis', tone: BadgeTone.active);
    }
    final low = item.availableStock <= _lowStock;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '${item.availableStock} porsi',
          style: ticketStyle.copyWith(
            fontSize: 13,
            letterSpacing: 0,
            color: low ? Palette.chili : Palette.ink,
          ),
        ),
        if (low)
          Text(
            'Stok menipis',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Palette.chili),
          ),
      ],
    );
  }
}
