import 'package:donburix/features/bowl_builder/data/demo_bowl_repository.dart';
import 'package:donburix/features/bowl_builder/domain/bowl_models.dart';
import 'package:donburix/features/bowl_builder/domain/bowl_validation.dart';
import 'package:flutter_test/flutter_test.dart';

Ingredient _demo(String id) =>
    demoIngredients.firstWhere((item) => item.id == id);

List<Ingredient> _standard() => [
  for (final id in ['rice', 'chicken', 'teriyaki', 'egg']) _demo(id),
];

Matcher _failure(String message) => throwsA(
  isA<BowlFailure>().having((error) => error.message, 'message', message),
);

void main() {
  group('BowlValidation.quantity', () {
    const message = 'Jumlah harus bilangan bulat antara 1 dan 10.';

    for (final (label, input, expected) in [
      ('null', null, message),
      ('kosong', '', message),
      ('hanya spasi', '   ', message),
      ('0 (min-1)', '0', message),
      ('1 (batas bawah)', '1', null),
      ('10 (batas atas)', '10', null),
      ('11 (maks+1)', '11', message),
      ('negatif', '-1', message),
      ('desimal', '1.5', message),
      ('huruf', 'dua', message),
      ('angka diapit spasi', ' 5 ', null),
    ]) {
      test('$label -> ${expected == null ? 'valid' : 'ditolak'}', () {
        expect(BowlValidation.quantity(input), expected);
      });
    }
  });

  group('BowlValidation.note', () {
    const message = 'Catatan maksimal 120 karakter.';

    for (final (label, input, expected) in [
      ('null boleh', null, null),
      ('kosong boleh', '', null),
      ('120 karakter (batas atas)', 'a' * 120, null),
      ('121 karakter (maks+1)', 'a' * 121, message),
      (
        '120 karakter diapit spasi dihitung setelah trim',
        ' ${'a' * 120} ',
        null,
      ),
      ('200 spasi saja dianggap kosong', ' ' * 200, null),
    ]) {
      test('$label -> ${expected == null ? 'valid' : 'ditolak'}', () {
        expect(BowlValidation.note(input), expected);
      });
    }
  });

  group('BowlValidation.ingredient', () {
    for (final category in IngredientCategory.values) {
      test('${category.name} opsional: belum memilih bukan kesalahan', () {
        expect(BowlValidation.ingredient(null, category, 1), isNull);
      });
    }

    test('bahan dari kategori lain ditolak', () {
      expect(
        BowlValidation.ingredient(_demo('rice'), IngredientCategory.protein, 1),
        'Kategori bahan tidak sesuai.',
      );
    });

    test('jumlah sama dengan stok (batas) diterima', () {
      // Tahu crispy punya stok 6.
      expect(
        BowlValidation.ingredient(_demo('tofu'), IngredientCategory.protein, 6),
        isNull,
      );
    });

    test('jumlah stok+1 ditolak dengan nama bahan dan porsi', () {
      expect(
        BowlValidation.ingredient(_demo('tofu'), IngredientCategory.protein, 7),
        'Stok Tahu crispy tidak cukup untuk 7 porsi.',
      );
    });

    test('bahan habis (stok 0) ditolak walau hanya 1 porsi', () {
      expect(
        BowlValidation.ingredient(_demo('beef'), IngredientCategory.protein, 1),
        'Stok Sapi yakiniku tidak cukup untuk 1 porsi.',
      );
    });
  });

  group('BowlValidation.validateDraft', () {
    test('satu bahan per kategori dengan stok cukup lolos', () {
      expect(
        () => BowlValidation.validateDraft(
          BowlDraft(ingredients: _standard(), quantity: 10, note: 'Pedas'),
        ),
        returnsNormally,
      );
    });

    for (final category in IngredientCategory.values) {
      test('tanpa ${category.name} tetap lolos', () {
        final rest = _standard()
            .where((item) => item.category != category)
            .toList();
        expect(
          () => BowlValidation.validateDraft(
            BowlDraft(ingredients: rest, quantity: 1, note: ''),
          ),
          returnsNormally,
        );
      });
    }

    test('satu bahan saja lolos', () {
      expect(
        () => BowlValidation.validateDraft(
          BowlDraft(ingredients: [_demo('rice')], quantity: 1, note: ''),
        ),
        returnsNormally,
      );
    });

    test('dua bahan dalam satu kategori ditolak', () {
      expect(
        () => BowlValidation.validateDraft(
          BowlDraft(
            ingredients: [_demo('rice'), _demo('brown-rice')],
            quantity: 1,
            note: '',
          ),
        ),
        _failure('Pilih paling banyak satu base.'),
      );
    });

    test('bowl kosong ditolak', () {
      expect(
        () => BowlValidation.validateDraft(
          BowlDraft(ingredients: const [], quantity: 1, note: ''),
        ),
        _failure('Pilih minimal satu bahan.'),
      );
    });

    for (final quantity in [0, 11]) {
      test('jumlah $quantity di luar 1..10 ditolak', () {
        expect(
          () => BowlValidation.validateDraft(
            BowlDraft(ingredients: _standard(), quantity: quantity, note: ''),
          ),
          _failure('Jumlah harus bilangan bulat antara 1 dan 10.'),
        );
      });
    }

    test('jumlah salah diperiksa sebelum catatan terlalu panjang', () {
      expect(
        () => BowlValidation.validateDraft(
          BowlDraft(ingredients: _standard(), quantity: 0, note: 'a' * 121),
        ),
        _failure('Jumlah harus bilangan bulat antara 1 dan 10.'),
      );
    });

    test('catatan 121 karakter ditolak', () {
      expect(
        () => BowlValidation.validateDraft(
          BowlDraft(ingredients: _standard(), quantity: 1, note: 'a' * 121),
        ),
        _failure('Catatan maksimal 120 karakter.'),
      );
    });
  });
}
