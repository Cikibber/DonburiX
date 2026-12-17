import 'package:donburix/features/bowl_builder/data/firestore_bowl_repository.dart';
import 'package:donburix/features/bowl_builder/domain/bowl_models.dart';
import 'package:donburix/features/orders/domain/geofence.dart';
import 'package:donburix/features/orders/domain/order_models.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

// 11 Dec 2026 10:00 WIB, as UTC.
final _now = DateTime.utc(2026, 12, 11, 3);

void main() {
  late FakeFirebaseFirestore db;

  FirestoreBowlRepository repoFor(String uid, String email) =>
      FirestoreBowlRepository(
        firestore: db,
        auth: MockFirebaseAuth(
          signedIn: true,
          mockUser: MockUser(uid: uid, email: email, displayName: 'Alice'),
        ),
        clock: () => _now,
      );

  setUp(() async {
    db = FakeFirebaseFirestore();
    for (final (i, (id, name, category, price, stock)) in [
      ('rice', 'Nasi putih', 'base', 6000, 20),
      ('chicken', 'Ayam teriyaki', 'protein', 14000, 12),
      ('teriyaki', 'Saus teriyaki', 'sauce', 2000, 20),
      ('egg', 'Telur', 'addon', 3000, 1),
      ('vegetables', 'Sayur segar', 'addon', 2000, 15),
    ].indexed) {
      await db.doc('ingredients/$id').set({
        'name': name,
        'category': category,
        'price': price,
        'stock': stock,
        'sortOrder': i,
      });
    }
  });

  Future<CheckoutDraft> draft(
    FirestoreBowlRepository repo, {
    List<String> ids = const ['rice', 'chicken', 'teriyaki', 'vegetables'],
    int quantity = 2,
    OrderType type = OrderType.takeaway,
  }) async {
    final catalog = {for (final i in await repo.loadIngredients()) i.id: i};
    final entry = await repo.addToCart(
      BowlDraft(
        ingredients: [for (final id in ids) catalog[id]!],
        quantity: quantity,
        note: '',
      ),
    );
    return CheckoutDraft(customerName: 'Alice', type: type, items: [entry]);
  }

  Future<int> stockOf(String id) async =>
      (await db.doc('ingredients/$id').get()).data()!['stock'] as int;

  test(
    'a bowl without sauce and add-on reserves only what was picked',
    () async {
      final repo = repoFor('a', 'a@x.com');
      final order = await repo.createOrder(
        await draft(repo, ids: ['rice', 'chicken'], quantity: 1),
      );
      final saved = (await db.doc('orders/${order.id}').get()).data()!;
      expect(saved['stockUse'], {'rice': 1, 'chicken': 1});
      expect(saved['totalAmount'], 20000);
      expect(await stockOf('teriyaki'), 20);
    },
  );

  group('catalogue', () {
    test('loads ingredients in sortOrder with live stock', () async {
      final items = await repoFor('a', 'a@x.com').loadIngredients();
      expect(items.map((i) => i.id), [
        'rice',
        'chicken',
        'teriyaki',
        'egg',
        'vegetables',
      ]);
      expect(items.first.category, IngredientCategory.base);
      expect(items.first.availableStock, 20);
    });

    test(
      'addToCart rejects an ingredient missing from the catalogue',
      () async {
        final repo = repoFor('a', 'a@x.com');
        await expectLater(
          repo.addToCart(
            BowlDraft(
              ingredients: const [
                Ingredient(
                  id: 'gold',
                  name: 'Emas',
                  category: IngredientCategory.addon,
                  price: 1,
                  availableStock: 1,
                ),
              ],
              quantity: 1,
              note: '',
            ),
          ),
          throwsA(isA<BowlFailure>()),
        );
      },
    );
  });

  group('checkout', () {
    test(
      'writes the DX order, counter step and exact stockUse together',
      () async {
        final repo = repoFor('alice', 'Alice@Example.com');
        final order = await repo.createOrder(await draft(repo));

        expect(order.displayId, 'DX-20261211-001');
        expect(order.totalPrice, 2 * (6000 + 14000 + 2000 + 2000));

        final doc = (await db.doc('orders/DX-20261211-001').get()).data()!;
        expect(doc['source'], 'donburix');
        expect(doc['userId'], 'alice');
        expect(doc['customerEmail'], 'Alice@Example.com');
        expect(doc['paymentStatus'], 'Unpaid');
        expect(doc['orderStatus'], 'Pending');
        expect(doc['stockUse'], {
          'rice': 2,
          'chicken': 2,
          'teriyaki': 2,
          'vegetables': 2,
        });
        expect((doc['items'] as List).single, containsPair('qty', 2));
        expect((doc['items'] as List).single, containsPair('price', 24000));

        final counter = (await db.doc('donburixCounters/20261211').get())
            .data()!;
        expect(counter['seq'], 1);
        expect(counter['lastOrderId'], 'DX-20261211-001');
        expect(await stockOf('rice'), 18);
        expect(await stockOf('chicken'), 10);
      },
    );

    test('next order continues the daily sequence', () async {
      final repo = repoFor('alice', 'alice@example.com');
      await repo.createOrder(await draft(repo, quantity: 1));
      final second = await repo.createOrder(await draft(repo, quantity: 1));
      expect(second.displayId, 'DX-20261211-002');
    });

    test('date is WIB even when the phone clock is another timezone', () async {
      // 23:30 UTC on 10 Dec = 06:30 WIB on 11 Dec.
      final repo = FirestoreBowlRepository(
        firestore: db,
        auth: MockFirebaseAuth(
          signedIn: true,
          mockUser: MockUser(uid: 'a', email: 'a@x.com'),
        ),
        clock: () => DateTime.utc(2026, 12, 10, 23, 30),
      );
      final order = await repo.createOrder(await draft(repo, quantity: 1));
      expect(order.displayId, startsWith('DX-20261211-'));
    });

    test('not enough stock: nothing is written', () async {
      final repo = repoFor('alice', 'alice@example.com');
      final cart = await draft(
        repo,
        ids: ['rice', 'chicken', 'teriyaki', 'egg'],
        quantity: 1,
      );
      // Someone else bought the last egg after it went into the cart.
      await db.doc('ingredients/egg').update({'stock': 0});
      await expectLater(
        repo.createOrder(cart),
        throwsA(
          isA<OrderFailure>().having(
            (e) => e.message,
            'message',
            'Stok Telur tidak cukup. Tersisa 0 porsi.',
          ),
        ),
      );
      expect((await db.collection('orders').get()).docs, isEmpty);
      expect(await stockOf('rice'), 20);
    });

    test('price comes from the server, not the cart', () async {
      final repo = repoFor('alice', 'alice@example.com');
      final cart = await draft(repo, quantity: 1);
      await db.doc('ingredients/chicken').update({'price': 15000});
      final order = await repo.createOrder(cart);
      expect(order.totalPrice, 6000 + 15000 + 2000 + 2000);
    });

    test('signed-out user cannot order', () async {
      final repo = FirestoreBowlRepository(
        firestore: db,
        auth: MockFirebaseAuth(),
        clock: () => _now,
      );
      final signedIn = repoFor('a', 'a@x.com');
      await expectLater(
        repo.createOrder(await draft(signedIn)),
        throwsA(isA<OrderFailure>()),
      );
    });
  });

  group('after checkout', () {
    late FirestoreBowlRepository alice;
    late Order order;

    setUp(() async {
      alice = repoFor('alice', 'alice@example.com');
      order = await alice.createOrder(await draft(alice));
    });

    test('cancel returns exactly the reserved stock', () async {
      final cancelled = await alice.cancelOrder(
        order.id,
        actorEmail: 'alice@example.com',
      );
      expect(cancelled.cancelled, isTrue);
      expect(
        (await db.doc('orders/${order.id}').get()).data()!['orderStatus'],
        'Cancelled',
      );
      expect(await stockOf('rice'), 20);
      expect(await stockOf('chicken'), 12);
    });

    test('cannot cancel someone else\'s order', () async {
      await expectLater(
        repoFor(
          'bob',
          'bob@example.com',
        ).cancelOrder(order.id, actorEmail: 'bob@example.com'),
        throwsA(isA<OrderFailure>()),
      );
    });

    test('cannot cancel once the kitchen started', () async {
      await db.doc('orders/${order.id}').update({'orderStatus': 'Cooking'});
      await expectLater(
        alice.cancelOrder(order.id, actorEmail: 'alice@example.com'),
        throwsA(isA<OrderFailure>()),
      );
    });

    test('arrive only raises the flag; status stays Pending', () async {
      final arrived = await alice.markArrived(
        order.id,
        Geofence.demoNearby,
        actorEmail: 'alice@example.com',
      );
      expect(arrived.arrived, isTrue);
      final doc = (await db.doc('orders/${order.id}').get()).data()!;
      expect(doc['arrived'], isTrue);
      expect(doc['orderStatus'], 'Pending');
    });

    test('arrive outside the radius is rejected', () async {
      await expectLater(
        alice.markArrived(
          order.id,
          Geofence.demoFar,
          actorEmail: 'alice@example.com',
        ),
        throwsA(isA<OrderFailure>()),
      );
    });

    test('kitchen advances Pending → Cooking → Ready → Delivered', () async {
      for (final expected in ['Cooking', 'Ready', 'Delivered']) {
        await alice.advanceStatus(order.id);
        expect(
          (await db.doc('orders/${order.id}').get()).data()!['orderStatus'],
          expected,
        );
      }
      await expectLater(
        alice.advanceStatus(order.id),
        throwsA(isA<OrderFailure>()),
      );
    });

    test('watchOrder maps remote status back to the app model', () async {
      await db.doc('orders/${order.id}').update({'orderStatus': 'Ready'});
      final seen = await alice.watchOrder(order.id).first;
      expect(seen.status, OrderStatus.ready);
      expect(seen.customerEmail, 'alice@example.com');
    });

    test(
      'customer list shows only own orders; staff see all DonburiX',
      () async {
        final bob = repoFor('bob', 'bob@example.com');
        await bob.createOrder(await draft(bob, quantity: 1));

        expect(
          (await alice.latestOrders()).map((o) => o.customerEmail).toSet(),
          {'alice@example.com'},
        );

        await db.doc('admins/staff').set({'role': 'staff'});
        final staff = repoFor('staff', 'staff@example.com');
        expect(await staff.latestOrders(), hasLength(2));
      },
    );

    test('lookup of another customer\'s order looks like not found', () async {
      expect(
        await alice.findByDisplayId(
          order.displayId.toLowerCase(),
          actorEmail: 'alice@example.com',
        ),
        isNotNull,
      );
      expect(
        await repoFor(
          'bob',
          'bob@example.com',
        ).findByDisplayId(order.displayId, actorEmail: 'bob@example.com'),
        isNull,
      );
    });
  });

  group('restock', () {
    test('adds to stock within 1..100', () async {
      final repo = repoFor('staff', 'staff@example.com');
      await repo.restock('egg', 10);
      expect(await stockOf('egg'), 11);
      await expectLater(repo.restock('egg', 0), throwsA(isA<BowlFailure>()));
      await expectLater(repo.restock('egg', 101), throwsA(isA<BowlFailure>()));
    });
  });
}
