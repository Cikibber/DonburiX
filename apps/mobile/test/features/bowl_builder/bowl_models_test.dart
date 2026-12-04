import 'package:donburix/features/bowl_builder/data/demo_bowl_repository.dart';
import 'package:donburix/features/bowl_builder/domain/bowl_models.dart';
import 'package:flutter_test/flutter_test.dart';

List<Ingredient> _standard() => demoIngredients
    .where((item) => ['rice', 'chicken', 'teriyaki', 'egg'].contains(item.id))
    .toList();

void main() {
  group('BowlDraft harga', () {
    test('harga satuan = jumlah harga semua bahan', () {
      // 6.000 + 14.000 + 2.000 + 3.000
      final draft = BowlDraft(ingredients: _standard(), quantity: 1, note: '');

      expect(draft.unitPrice, 25000);
    });

    test('total = harga satuan x jumlah porsi', () {
      final draft = BowlDraft(ingredients: _standard(), quantity: 3, note: '');

      expect(draft.totalPrice, 75000);
    });

    test('tanpa bahan harganya nol', () {
      final draft = BowlDraft(ingredients: const [], quantity: 5, note: '');

      expect(draft.unitPrice, 0);
      expect(draft.totalPrice, 0);
    });

    test('daftar bahan tidak bisa diubah setelah dibuat', () {
      final draft = BowlDraft(ingredients: _standard(), quantity: 1, note: '');

      expect(
        () => draft.ingredients.add(demoIngredients.first),
        throwsUnsupportedError,
      );
    });

    test('mengubah list sumber tidak mengubah draft (salinan defensif)', () {
      final source = _standard();
      final draft = BowlDraft(ingredients: source, quantity: 1, note: '');

      source.clear();

      expect(draft.ingredients, hasLength(4));
      expect(draft.unitPrice, 25000);
    });
  });

  group('Ingredient JSON', () {
    test('toJson tidak menyimpan stok', () {
      final json = demoIngredients.first.toJson();

      expect(json, {
        'id': 'rice',
        'name': 'Nasi putih',
        'category': 'base',
        'price': 6000,
      });
    });

    test('fromJson memulihkan data dengan stok 0 (stok dari server)', () {
      final restored = Ingredient.fromJson(demoIngredients[2].toJson());

      expect(restored.id, 'chicken');
      expect(restored.category, IngredientCategory.protein);
      expect(restored.price, 14000);
      expect(restored.availableStock, 0);
    });

    test('kategori tidak dikenal ditolak', () {
      expect(
        () => Ingredient.fromJson({
          'id': 'x',
          'name': 'X',
          'category': 'dessert',
          'price': 1000,
        }),
        throwsArgumentError,
      );
    });
  });

  group('CartEntry JSON', () {
    test('roundtrip mempertahankan id, jumlah, catatan, dan harga', () {
      final entry = CartEntry(
        id: 'local-7',
        bowl: BowlDraft(ingredients: _standard(), quantity: 2, note: 'Pedas'),
      );

      final restored = CartEntry.fromJson(entry.toJson());

      expect(restored.id, 'local-7');
      expect(restored.bowl.quantity, 2);
      expect(restored.bowl.note, 'Pedas');
      expect(restored.bowl.ingredients.map((item) => item.id), [
        'rice',
        'chicken',
        'teriyaki',
        'egg',
      ]);
      expect(restored.bowl.totalPrice, 50000);
    });
  });

  group('formatRupiah', () {
    for (final (amount, expected) in [
      (0, 'Rp 0'),
      (999, 'Rp 999'),
      (1000, 'Rp 1.000'),
      (25000, 'Rp 25.000'),
      (999999, 'Rp 999.999'),
      (1000000, 'Rp 1.000.000'),
      (1234567890, 'Rp 1.234.567.890'),
    ]) {
      test('$amount -> $expected', () {
        expect(formatRupiah(amount), expected);
      });
    }
  });
}
