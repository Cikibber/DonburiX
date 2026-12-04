import 'package:donburix/features/orders/domain/order_models.dart';
import 'package:donburix/features/orders/domain/order_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OrderIdRules.next', () {
    final day = DateTime(2026, 10, 23);

    for (final (sequence, expected) in [
      (1, 'DX-20261023-001'),
      (42, 'DX-20261023-042'),
      (OrderIdRules.maxDailySequence, 'DX-20261023-999'),
    ]) {
      test('urutan $sequence -> $expected', () {
        expect(OrderIdRules.next(createdAt: day, sequence: sequence), expected);
      });
    }

    for (final sequence in [-1, 0, OrderIdRules.maxDailySequence + 1]) {
      test('urutan $sequence di luar 1..999 ditolak', () {
        expect(
          () => OrderIdRules.next(createdAt: day, sequence: sequence),
          throwsArgumentError,
        );
      });
    }

    test('bulan dan tanggal satu digit diberi nol di depan', () {
      expect(
        OrderIdRules.next(createdAt: DateTime(2026, 1, 5), sequence: 1),
        'DX-20260105-001',
      );
    });

    test('jam pemesanan tidak memengaruhi tanggal nomor', () {
      expect(
        OrderIdRules.next(
          createdAt: DateTime(2026, 12, 31, 23, 59, 59),
          sequence: 3,
        ),
        'DX-20261231-003',
      );
    });
  });

  group('OrderIdRules.isValid', () {
    for (final (label, input, expected) in [
      ('nomor resmi', 'DX-20261023-007', true),
      ('diapit spasi tetap valid', '  DX-20261023-007 ', true),
      ('huruf kecil belum dinormalisasi', 'dx-20261023-007', false),
      ('urutan dua digit', 'DX-20261023-07', false),
      ('urutan empat digit', 'DX-20261023-0007', false),
      ('tanggal tujuh digit', 'DX-2026102-007', false),
      ('awalan lain', 'DY-20261023-007', false),
      ('ada akhiran tambahan', 'DX-20261023-007X', false),
      ('pemisah bukan tanda hubung', 'DX_20261023_007', false),
      ('kosong', '', false),
      ('bulan 13 tidak ada', 'DX-20261399-001', false),
      ('tanggal 31 November tidak ada', 'DX-20261131-001', false),
      ('29 Februari tahun kabisat', 'DX-20280229-001', true),
      ('29 Februari bukan tahun kabisat', 'DX-20260229-001', false),
      ('urutan 000 tidak pernah dibuat', 'DX-20261023-000', false),
    ]) {
      test('$label -> ${expected ? 'valid' : 'tidak valid'}', () {
        expect(OrderIdRules.isValid(input), expected);
      });
    }

    test('hasil normalize dari input pelanggan lolos isValid', () {
      final normalized = OrderIdRules.normalize('\t dx-20261023-007 \n');

      expect(normalized, 'DX-20261023-007');
      expect(OrderIdRules.isValid(normalized), isTrue);
    });
  });

  group('formatOrderTime', () {
    for (final (time, expected) in [
      (DateTime(2026, 11, 12, 19, 5), '12/11 19:05'),
      (DateTime(2026, 1, 1, 0, 0), '01/01 00:00'),
      (DateTime(2026, 12, 31, 23, 59), '31/12 23:59'),
    ]) {
      test('$time -> $expected', () {
        expect(formatOrderTime(time), expected);
      });
    }
  });

  group('OrderEta.estimate batas jepit', () {
    for (final (label, active, order, type, expected) in [
      ('dine-in tanpa porsi naik ke minimum', 0, 0, OrderType.dineIn, 8),
      ('dine-in 2 porsi tepat di atas minimum', 1, 1, OrderType.dineIn, 10),
      ('dine-in 19 porsi tepat di bawah maksimum', 19, 0, OrderType.dineIn, 44),
      ('dine-in 20 porsi dijepit maksimum', 20, 0, OrderType.dineIn, 45),
      ('takeaway tanpa porsi = minimum + kemas', 0, 0, OrderType.takeaway, 8),
      ('takeaway 18 porsi di bawah maksimum', 10, 8, OrderType.takeaway, 44),
      ('takeaway 19 porsi dijepit maksimum', 10, 9, OrderType.takeaway, 45),
    ]) {
      test('$label -> $expected menit', () {
        expect(
          OrderEta.estimate(
            activePortions: active,
            orderPortions: order,
            type: type,
          ),
          expected,
        );
      });
    }

    test('porsi antrean dan porsi pesanan berbobot sama', () {
      int eta(int active, int order) => OrderEta.estimate(
        activePortions: active,
        orderPortions: order,
        type: OrderType.dineIn,
      );

      expect(eta(3, 2), eta(2, 3));
      expect(eta(5, 0), eta(0, 5));
    });

    test('porsi pesanan negatif ditolak', () {
      expect(
        () => OrderEta.estimate(
          activePortions: 0,
          orderPortions: -1,
          type: OrderType.takeaway,
        ),
        throwsArgumentError,
      );
    });
  });

  group('OrderStatusFlow', () {
    for (final (current, expected) in [
      (OrderStatus.placed, OrderStatus.preparing),
      (OrderStatus.preparing, OrderStatus.ready),
      (OrderStatus.ready, OrderStatus.completed),
      (OrderStatus.completed, null),
    ]) {
      test('next(${current.name}) -> ${expected?.name ?? 'tidak ada'}', () {
        expect(OrderStatusFlow.next(current), expected);
      });
    }

    for (final from in OrderStatus.values) {
      for (final to in OrderStatus.values) {
        final allowed = to.index == from.index + 1;
        test('${from.name} -> ${to.name} ${allowed ? 'boleh' : 'ditolak'}', () {
          expect(OrderStatusFlow.canAdvanceTo(from, to), allowed);
        });
      }
    }
  });

  group('OrderCancellation.canCancel', () {
    Order order(OrderStatus status, {bool cancelled = false}) => Order(
      id: 'order-1',
      displayId: 'DX-20261023-001',
      customerName: 'Budi',
      type: OrderType.takeaway,
      items: const [],
      totalPrice: 0,
      status: status,
      createdAt: DateTime(2026, 10, 23),
      cancelled: cancelled,
    );

    for (final status in [OrderStatus.ready, OrderStatus.completed]) {
      test('status ${status.name} tidak bisa dibatalkan', () {
        expect(OrderCancellation.canCancel(order(status)), isFalse);
      });
    }
  });
}
