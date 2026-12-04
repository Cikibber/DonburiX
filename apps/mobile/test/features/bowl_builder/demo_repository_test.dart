import 'package:donburix/features/bowl_builder/data/demo_bowl_repository.dart';
import 'package:donburix/features/bowl_builder/domain/bowl_models.dart';
import 'package:donburix/features/orders/domain/geofence.dart';
import 'package:donburix/features/orders/domain/order_models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

BowlDraft _bowl({int quantity = 1, String note = ''}) => BowlDraft(
  ingredients: demoIngredients
      .where((item) => ['rice', 'chicken', 'teriyaki', 'egg'].contains(item.id))
      .toList(),
  quantity: quantity,
  note: note,
);

CheckoutDraft _checkout({
  String name = 'Budi',
  List<CartEntry>? items,
  OrderType type = OrderType.takeaway,
}) => CheckoutDraft(
  customerName: name,
  customerEmail: 'budi@mail.com',
  type: type,
  items: items ?? [CartEntry(id: 'entry-1', bowl: _bowl())],
);

Matcher _orderFailure(String message) => throwsA(
  isA<OrderFailure>().having((error) => error.message, 'message', message),
);

void main() {
  setUp(() {
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) {};
    addTearDown(() => debugPrint = original);
  });

  group('DemoBowlRepository katalog', () {
    test('skenario empty mengembalikan katalog kosong', () async {
      expect(await DemoBowlRepository(scenario: 'empty').loadIngredients(), []);
    });

    test(
      'skenario error gagal sekali lalu berhasil saat dicoba lagi',
      () async {
        final repository = DemoBowlRepository(scenario: 'error');

        await expectLater(
          repository.loadIngredients(),
          throwsA(isA<BowlFailure>()),
        );
        expect(await repository.loadIngredients(), hasLength(9));
      },
    );
  });

  group('DemoBowlRepository keranjang', () {
    test('bahan dengan id tidak dikenal ditolak', () async {
      final repository = DemoBowlRepository();
      const fake = Ingredient(
        id: 'caviar',
        name: 'Kaviar',
        category: IngredientCategory.addon,
        price: 1,
        availableStock: 99,
      );

      await expectLater(
        repository.addToCart(
          BowlDraft(
            ingredients: [..._bowl().ingredients.take(3), fake],
            quantity: 1,
            note: '',
          ),
        ),
        throwsA(
          isA<BowlFailure>().having(
            (error) => error.message,
            'message',
            'Bahan tidak ditemukan.',
          ),
        ),
      );
    });

    test('id entri keranjang naik berurutan', () async {
      final repository = DemoBowlRepository();

      final first = await repository.addToCart(_bowl());
      final second = await repository.addToCart(_bowl());

      expect(first.id, 'local-1');
      expect(second.id, 'local-2');
    });
  });

  group('DemoBowlRepository checkout', () {
    test('nama kosong ditolak sebelum menyimpan', () async {
      final repository = DemoBowlRepository();

      await expectLater(
        repository.createOrder(_checkout(name: '   ')),
        _orderFailure('Nama pemesan wajib diisi.'),
      );
      expect(await repository.latestOrders(), isEmpty);
    });

    test('keranjang kosong ditolak', () async {
      await expectLater(
        DemoBowlRepository().createOrder(_checkout(items: const [])),
        _orderFailure('Keranjang masih kosong.'),
      );
    });

    test('nama dipangkas dan total dihitung dari semua item', () async {
      final order = await DemoBowlRepository().createOrder(
        _checkout(
          name: '  Budi  ',
          items: [
            CartEntry(id: 'a', bowl: _bowl(quantity: 2)),
            CartEntry(id: 'b', bowl: _bowl(quantity: 1)),
          ],
        ),
      );

      expect(order.customerName, 'Budi');
      expect(order.customerEmail, 'budi@mail.com');
      expect(order.totalPrice, 75000);
      expect(order.totalPortions, 3);
    });

    test('pesanan terbaru tampil paling atas di riwayat', () async {
      final repository = DemoBowlRepository();
      final first = await repository.createOrder(_checkout());
      final second = await repository.createOrder(_checkout());

      final orders = await repository.latestOrders();

      expect(orders.map((order) => order.id), [second.id, first.id]);
    });
  });

  group('DemoBowlRepository aturan pesanan', () {
    test('pesanan yang sudah dibatalkan tidak bisa dibatalkan lagi', () async {
      final repository = DemoBowlRepository();
      final order = await repository.createOrder(_checkout());
      await repository.cancelOrder(order.id);

      await expectLater(
        repository.cancelOrder(order.id),
        throwsA(isA<OrderFailure>()),
      );
    });

    test('sinyal tiba kedua kali ditolak', () async {
      final repository = DemoBowlRepository();
      final order = await repository.createOrder(_checkout());
      await repository.markArrived(order.id, Geofence.demoNearby);

      await expectLater(
        repository.markArrived(order.id, Geofence.demoNearby),
        _orderFailure('Dapur sudah menyiapkan pesanan ini.'),
      );
    });

    test('memantau pesanan yang tidak ada melempar error', () async {
      await expectLater(
        DemoBowlRepository().watchOrder('order-404'),
        emitsError(isA<OrderFailure>()),
      );
    });

    for (final amount in [1, 100]) {
      test('restok batas $amount diterima', () async {
        final repository = DemoBowlRepository();

        await repository.restock('beef', amount);

        final beef = (await repository.loadIngredients()).firstWhere(
          (item) => item.id == 'beef',
        );
        expect(beef.availableStock, amount);
      });
    }
  });
}
