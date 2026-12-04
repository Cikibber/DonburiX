import 'package:donburix/features/bowl_builder/data/demo_bowl_repository.dart';
import 'package:donburix/features/bowl_builder/domain/bowl_models.dart';
import 'package:donburix/features/orders/domain/order_models.dart';
import 'package:flutter_test/flutter_test.dart';

CartEntry _entry(String id, int quantity) => CartEntry(
  id: id,
  bowl: BowlDraft(
    ingredients: demoIngredients
        .where(
          (item) => ['rice', 'chicken', 'teriyaki', 'egg'].contains(item.id),
        )
        .toList(),
    quantity: quantity,
    note: 'Catatan $id',
  ),
);

Order _order({List<CartEntry>? items}) => Order(
  id: 'order-1',
  displayId: 'DX-20261023-001',
  customerName: 'Budi',
  customerEmail: 'budi@mail.com',
  type: OrderType.takeaway,
  items: items ?? [_entry('a', 2), _entry('b', 3)],
  totalPrice: 125000,
  status: OrderStatus.placed,
  createdAt: DateTime(2026, 10, 23, 12, 30),
  estimatedMinutes: 16,
);

void main() {
  group('Order.totalPortions', () {
    test('menjumlahkan porsi semua item', () {
      expect(_order().totalPortions, 5);
    });

    test('pesanan tanpa item berisi nol porsi', () {
      expect(_order(items: const []).totalPortions, 0);
    });
  });

  group('Order.copyWith', () {
    test('hanya mengubah field yang diberikan', () {
      final original = _order();

      final updated = original.copyWith(
        status: OrderStatus.preparing,
        arrived: true,
      );

      expect(updated.status, OrderStatus.preparing);
      expect(updated.arrived, isTrue);
      expect(updated.id, original.id);
      expect(updated.displayId, original.displayId);
      expect(updated.customerEmail, original.customerEmail);
      expect(updated.estimatedMinutes, 16);
      expect(updated.cancelled, isFalse);
      expect(updated.createdAt, original.createdAt);
    });

    test('tidak mengubah objek asli (immutable)', () {
      final original = _order();

      original.copyWith(status: OrderStatus.completed, cancelled: true);

      expect(original.status, OrderStatus.placed);
      expect(original.cancelled, isFalse);
    });
  });

  group('Order JSON', () {
    test('roundtrip mempertahankan semua field', () {
      final original = _order().copyWith(
        status: OrderStatus.ready,
        cancelled: true,
        arrived: true,
      );

      final restored = Order.fromJson(original.toJson());

      expect(restored.id, original.id);
      expect(restored.displayId, original.displayId);
      expect(restored.customerName, 'Budi');
      expect(restored.customerEmail, 'budi@mail.com');
      expect(restored.type, OrderType.takeaway);
      expect(restored.status, OrderStatus.ready);
      expect(restored.createdAt, original.createdAt);
      expect(restored.estimatedMinutes, 16);
      expect(restored.cancelled, isTrue);
      expect(restored.arrived, isTrue);
      expect(restored.totalPrice, 125000);
      expect(restored.totalPortions, 5);
      expect(restored.items.last.bowl.note, 'Catatan b');
    });

    test('data lama tanpa field opsional memakai nilai bawaan', () {
      final json = _order().toJson()
        ..remove('customerEmail')
        ..remove('estimatedMinutes')
        ..remove('cancelled')
        ..remove('arrived');

      final restored = Order.fromJson(json);

      expect(restored.customerEmail, '');
      expect(restored.estimatedMinutes, 0);
      expect(restored.cancelled, isFalse);
      expect(restored.arrived, isFalse);
    });

    test('item hasil fromJson tidak bisa diubah', () {
      final restored = Order.fromJson(_order().toJson());

      expect(() => restored.items.add(_entry('c', 1)), throwsUnsupportedError);
    });

    test('status tidak dikenal ditolak', () {
      final json = _order().toJson()..['status'] = 'shipped';

      expect(() => Order.fromJson(json), throwsArgumentError);
    });

    test('tipe pesanan disimpan dengan nama enum', () {
      final dineIn = Order.fromJson(
        _order().toJson()..['type'] = OrderType.dineIn.name,
      );

      expect(_order().toJson()['type'], 'takeaway');
      expect(dineIn.type, OrderType.dineIn);
    });
  });

  group('validateCustomerName', () {
    for (final (label, input, expected) in [
      ('null', null, 'Nama pemesan wajib diisi.'),
      ('hanya spasi', '   ', 'Nama pemesan wajib diisi.'),
      ('41 karakter', 'B' * 41, 'Nama pemesan maksimal 40 karakter.'),
      ('nama diapit spasi', '  Budi  ', null),
    ]) {
      test('$label -> ${expected ?? 'valid'}', () {
        expect(validateCustomerName(input), expected);
      });
    }
  });
}
