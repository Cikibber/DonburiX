import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide GeoPoint, Order;
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/security_log.dart';
import '../../orders/domain/geofence.dart';
import '../../orders/domain/order_models.dart';
import '../../orders/domain/order_rules.dart';
import '../domain/bowl_models.dart';
import '../domain/bowl_repository.dart';
import '../domain/bowl_validation.dart';

/// Orders, stock and the DX counter in the shared Firebase project
/// (same `orders` collection the sales tracker reads).
///
/// Every write matches `firestore.rules` in the ricebowltracker repo: an
/// order is created together with its counter step and stock reservation
/// in one transaction, and a cancel returns the stock in one transaction.
class FirestoreBowlRepository implements BowlRepository {
  FirestoreBowlRepository({
    required this.firestore,
    required this.auth,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;
  final DateTime Function() _clock;
  int _cartSequence = 0;
  Future<bool>? _staff;
  String? _staffUid;

  static const menuItemId = 'donburix-bowl';

  CollectionReference<Map<String, dynamic>> get _orders =>
      firestore.collection('orders');
  CollectionReference<Map<String, dynamic>> get _ingredients =>
      firestore.collection('ingredients');

  User get _user {
    final user = auth.currentUser;
    if (user == null || user.email == null) {
      throw const OrderFailure('Silakan masuk terlebih dahulu.');
    }
    return user;
  }

  // ─── Mapping ───────────────────────────────────────────────────────────

  static const _statusToRemote = {
    OrderStatus.placed: 'Pending',
    OrderStatus.preparing: 'Cooking',
    OrderStatus.ready: 'Ready',
    OrderStatus.completed: 'Delivered',
  };

  static OrderStatus _statusFrom(String? remote) => switch (remote) {
    'Cooking' => OrderStatus.preparing,
    'Ready' => OrderStatus.ready,
    'Delivered' => OrderStatus.completed,
    _ => OrderStatus.placed,
  };

  static Ingredient _ingredientFrom(String id, Map<String, dynamic> data) =>
      Ingredient(
        id: id,
        name: data['name'] as String? ?? id,
        category:
            IngredientCategory.values.asNameMap()[data['category']] ??
            IngredientCategory.addon,
        price: (data['price'] as num?)?.toInt() ?? 0,
        availableStock: (data['stock'] as num?)?.toInt() ?? 0,
      );

  static CartEntry _entryFrom(Map<String, dynamic> item, int index) {
    final ingredients = item['ingredients'] as List?;
    return CartEntry(
      id: 'item-$index',
      bowl: BowlDraft(
        ingredients: ingredients == null
            // Order typed in by the tracker admin: one line, no breakdown.
            ? [
                Ingredient(
                  id: item['menuItemId'] as String? ?? 'item',
                  name: item['name'] as String? ?? 'Item',
                  category: IngredientCategory.addon,
                  price: (item['price'] as num?)?.toInt() ?? 0,
                  availableStock: 0,
                ),
              ]
            : [
                for (final raw in ingredients)
                  Ingredient.fromJson(Map<String, Object?>.from(raw as Map)),
              ],
        quantity: (item['qty'] as num?)?.toInt() ?? 1,
        note: item['note'] as String? ?? '',
      ),
    );
  }

  Order _orderFrom(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    final remoteStatus = d['orderStatus'] as String?;
    final items = d['items'] as List? ?? const [];
    return Order(
      id: doc.id,
      displayId: d['orderId'] as String? ?? doc.id,
      customerName: d['customerName'] as String? ?? '',
      customerEmail: (d['customerEmail'] as String? ?? '').toLowerCase(),
      type: d['orderType'] == 'dineIn' ? OrderType.dineIn : OrderType.takeaway,
      items: List.unmodifiable([
        for (final (i, item) in items.indexed)
          _entryFrom(Map<String, dynamic>.from(item as Map), i),
      ]),
      totalPrice: (d['totalAmount'] as num?)?.toInt() ?? 0,
      status: _statusFrom(remoteStatus),
      // Null while the server timestamp of a fresh local write is pending.
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? _clock(),
      estimatedMinutes: (d['estimatedMinutes'] as num?)?.toInt() ?? 0,
      cancelled: remoteStatus == 'Cancelled',
      arrived: d['arrived'] as bool? ?? false,
    );
  }

  static String dayKey(DateTime time) =>
      '${time.year.toString().padLeft(4, '0')}'
      '${time.month.toString().padLeft(2, '0')}'
      '${time.day.toString().padLeft(2, '0')}';

  Future<T> _guard<T>(Future<T> Function() body, String message) async {
    try {
      return await body();
    } on FirebaseException catch (error) {
      logSecurityEvent('firestore.error', fields: {'code': error.code});
      if (error.code == 'permission-denied') {
        throw const OrderFailure('Akses ditolak.');
      }
      throw OrderFailure(message);
    }
  }

  Future<bool> _isStaff() {
    final uid = auth.currentUser?.uid;
    if (uid == null) return Future.value(false);
    if (_staffUid != uid) {
      _staffUid = uid;
      // A failed check is not cached: the next call retries, and the error
      // reaches the caller instead of silently meaning "not staff".
      final check = firestore.doc('admins/$uid').get().then((d) => d.exists);
      check.then(
        (_) {},
        onError: (Object _) {
          if (identical(_staff, check)) _staffUid = null;
        },
      );
      _staff = check;
    }
    return _staff!;
  }

  /// Staff see every DonburiX order (kitchen); customers only their own.
  Future<Query<Map<String, dynamic>>> _visibleOrders() async {
    final query = await _isStaff()
        ? _orders.where('source', isEqualTo: 'donburix')
        : _orders.where('userId', isEqualTo: _user.uid);
    return query.orderBy('createdAt', descending: true).limit(100);
  }

  // ─── Catalogue and cart ────────────────────────────────────────────────

  @override
  Future<List<Ingredient>> loadIngredients() async {
    try {
      final snap = await _ingredients.orderBy('sortOrder').get();
      return [for (final doc in snap.docs) _ingredientFrom(doc.id, doc.data())];
    } on FirebaseException {
      throw const BowlFailure(
        'Pilihan bahan belum dapat dimuat. Silakan coba lagi.',
      );
    }
  }

  @override
  Future<CartEntry> addToCart(BowlDraft draft) async {
    final catalog = {for (final item in await loadIngredients()) item.id: item};
    final canonical = [
      for (final selected in draft.ingredients)
        catalog[selected.id] ??
            (throw const BowlFailure('Bahan tidak ditemukan.')),
    ];
    final checked = BowlDraft(
      ingredients: canonical,
      quantity: draft.quantity,
      note: draft.note.trim(),
    );
    BowlValidation.validateDraft(checked);
    return CartEntry(id: 'local-${++_cartSequence}', bowl: checked);
  }

  @override
  Stream<void> get stockChanges => _ingredients.snapshots().skip(1).map((_) {});

  // ─── Orders ────────────────────────────────────────────────────────────

  @override
  Future<Order> createOrder(CheckoutDraft draft) async {
    final nameError = validateCustomerName(draft.customerName);
    if (nameError != null) throw OrderFailure(nameError);
    if (draft.items.isEmpty) {
      throw const OrderFailure('Keranjang masih kosong.');
    }
    final user = _user;
    final now = _clock();
    // Rules only accept today's date in WIB, whatever the phone's timezone.
    final wib = now.toUtc().add(const Duration(hours: 7));
    final counterRef = firestore.doc('donburixCounters/${dayKey(wib)}');

    final required = <String, int>{};
    for (final entry in draft.items) {
      for (final item in entry.bowl.ingredients) {
        required[item.id] = (required[item.id] ?? 0) + entry.bowl.quantity;
      }
    }

    return _guard(
      () => firestore.runTransaction((tx) async {
        // All reads first: Firestore transactions forbid reads after writes.
        final counter = await tx.get(counterRef);
        final stock = <String, Ingredient>{};
        for (final id in required.keys) {
          final snap = await tx.get(_ingredients.doc(id));
          if (!snap.exists) throw const OrderFailure('Bahan tidak ditemukan.');
          stock[id] = _ingredientFrom(id, snap.data()!);
        }

        final sequence = ((counter.data()?['seq'] as num?)?.toInt() ?? 0) + 1;
        if (sequence > OrderIdRules.maxDailySequence) {
          throw const OrderFailure(
            'Batas ${OrderIdRules.maxDailySequence} pesanan per hari tercapai. '
            'Silakan pesan kembali besok.',
          );
        }
        for (final MapEntry(key: id, value: need) in required.entries) {
          final available = stock[id]!.availableStock;
          if (available < need) {
            throw OrderFailure(
              'Stok ${stock[id]!.name} tidak cukup. Tersisa $available porsi.',
            );
          }
        }

        // Prices and names come from the server, never from the cart.
        final entries = <CartEntry>[];
        for (final entry in draft.items) {
          final bowl = BowlDraft(
            ingredients: [
              for (final item in entry.bowl.ingredients) stock[item.id]!,
            ],
            quantity: entry.bowl.quantity,
            note: entry.bowl.note,
          );
          try {
            BowlValidation.validateDraft(bowl);
          } on BowlFailure catch (error) {
            throw OrderFailure(error.message);
          }
          entries.add(CartEntry(id: entry.id, bowl: bowl));
        }
        final total = entries.fold(0, (acc, e) => acc + e.bowl.totalPrice);
        final portions = entries.fold(0, (acc, e) => acc + e.bowl.quantity);
        // ponytail: customers cannot read other orders, so the estimate uses
        // this order's portions only; the kitchen sees the real queue.
        final eta = OrderEta.estimate(
          activePortions: portions,
          orderPortions: 0,
          type: draft.type,
        );
        final id = OrderIdRules.next(createdAt: wib, sequence: sequence);
        final name = draft.customerName.trim();

        tx.set(counterRef, {
          'seq': sequence,
          'lastOrderId': id,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.set(_orders.doc(id), {
          'orderId': id,
          'source': 'donburix',
          'userId': user.uid,
          'customerName': name,
          'customerNameLower': name.toLowerCase(),
          'customerEmail': user.email,
          'orderType': draft.type == OrderType.dineIn ? 'dineIn' : 'takeaway',
          'items': [
            for (final e in entries)
              {
                'menuItemId': menuItemId,
                'name':
                    'Bowl: ${e.bowl.ingredients.map((i) => i.name).join(', ')}',
                'qty': e.bowl.quantity,
                'price': e.bowl.unitPrice,
                'note': e.bowl.note,
                'ingredients': [
                  for (final item in e.bowl.ingredients) item.toJson(),
                ],
              },
          ],
          // Rules check every stock write against this map.
          'stockUse': required,
          'totalAmount': total,
          'paymentStatus': 'Unpaid',
          'orderStatus': 'Pending',
          'spiceLevel': 'Normal',
          'deliveryNotes': '',
          'discountCode': null,
          'estimatedMinutes': eta,
          'arrived': false,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        for (final MapEntry(key: ingredientId, value: need)
            in required.entries) {
          tx.update(_ingredients.doc(ingredientId), {
            'stock': stock[ingredientId]!.availableStock - need,
            'lastOrderId': id,
          });
        }

        return Order(
          id: id,
          displayId: id,
          customerName: name,
          customerEmail: user.email!.toLowerCase(),
          type: draft.type,
          items: List.unmodifiable(entries),
          totalPrice: total,
          status: OrderStatus.placed,
          createdAt: now,
          estimatedMinutes: eta,
        );
      }),
      'Pesanan belum tersimpan. Silakan coba lagi.',
    );
  }

  @override
  Future<List<Order>> latestOrders() => _guard(() async {
    final snap = await (await _visibleOrders()).get();
    return [for (final doc in snap.docs) _orderFrom(doc)];
  }, 'Riwayat pesanan belum dapat dimuat. Silakan coba lagi.');

  @override
  Stream<List<Order>> watchOrders() async* {
    final query = await _visibleOrders();
    yield* query
        .snapshots()
        .map((snap) => [for (final doc in snap.docs) _orderFrom(doc)])
        .handleError((Object error) {
          throw const OrderFailure(
            'Riwayat pesanan belum dapat dimuat. Silakan coba lagi.',
          );
        }, test: (error) => error is FirebaseException);
  }

  @override
  Stream<Order> watchOrder(String orderId) => _orders
      .doc(orderId)
      .snapshots()
      .map((doc) {
        if (!doc.exists) throw const OrderFailure('Pesanan tidak ditemukan.');
        return _orderFrom(doc);
      })
      .handleError((Object error) {
        throw const OrderFailure('Pesanan tidak ditemukan.');
      }, test: (error) => error is FirebaseException);

  @override
  Future<Order?> findByDisplayId(String displayId, {String? actorEmail}) async {
    final id = OrderIdRules.normalize(displayId);
    if (!OrderIdRules.isValid(id)) return null;
    try {
      final doc = await _orders.doc(id).get();
      if (!doc.exists) return null;
      final order = _orderFrom(doc);
      if (actorEmail != null && order.customerEmail != actorEmail) return null;
      return order;
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') {
        throw const OrderFailure(
          'Pesanan belum dapat dicari. Periksa koneksi.',
        );
      }
      // Someone else's order: same answer as "not found".
      logSecurityEvent('order.access_denied', fields: {'action': 'lookup'});
      return null;
    }
  }

  Future<Order> _ownedOrder(
    Transaction tx,
    String orderId,
    String? email,
  ) async {
    final doc = await tx.get(_orders.doc(orderId));
    if (!doc.exists) throw const OrderFailure('Pesanan tidak ditemukan.');
    final order = _orderFrom(doc);
    if (email != null && order.customerEmail != email) {
      throw const OrderFailure('Pesanan tidak ditemukan.');
    }
    return order;
  }

  @override
  Future<Order> advanceStatus(String orderId) => _guard(
    () => firestore.runTransaction((tx) async {
      final order = await _ownedOrder(tx, orderId, null);
      if (order.cancelled) {
        throw const OrderFailure('Pesanan sudah dibatalkan.');
      }
      final next = OrderStatusFlow.next(order.status);
      if (next == null) throw const OrderFailure('Pesanan sudah selesai.');
      tx.update(_orders.doc(orderId), {
        'orderStatus': _statusToRemote[next],
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return order.copyWith(status: next);
    }),
    'Status belum tersimpan. Silakan coba lagi.',
  );

  @override
  Future<Order> cancelOrder(String orderId, {String? actorEmail}) => _guard(
    () => firestore.runTransaction((tx) async {
      final order = await _ownedOrder(tx, orderId, actorEmail);
      if (!OrderCancellation.canCancel(order)) {
        throw const OrderFailure(OrderCancellation.rejectedMessage);
      }
      // Return exactly what checkout reserved; the rules check this map.
      final orderDoc = await tx.get(_orders.doc(orderId));
      final release = {
        for (final MapEntry(:key, :value)
            in (orderDoc.data()?['stockUse'] as Map? ?? const {}).entries)
          key as String: (value as num).toInt(),
      };
      final stock = <String, int>{};
      for (final id in release.keys) {
        final snap = await tx.get(_ingredients.doc(id));
        final current = snap.data()?['stock'];
        if (current is! num) {
          throw const OrderFailure(
            'Data stok tidak lengkap. Hubungi kasir untuk membatalkan.',
          );
        }
        stock[id] = current.toInt();
      }
      tx.update(_orders.doc(orderId), {
        'orderStatus': 'Cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      for (final MapEntry(key: id, value: amount) in stock.entries) {
        tx.update(_ingredients.doc(id), {
          'stock': amount + release[id]!,
          'lastOrderId': orderId,
        });
      }
      return order.copyWith(cancelled: true);
    }),
    'Pesanan belum dapat dibatalkan. Silakan coba lagi.',
  );

  @override
  Future<Order> markArrived(
    String orderId,
    GeoPoint location, {
    String? actorEmail,
  }) => _guard(
    () => firestore.runTransaction((tx) async {
      final order = await _ownedOrder(tx, orderId, actorEmail);
      if (order.cancelled) {
        throw const OrderFailure('Pesanan sudah dibatalkan.');
      }
      if (order.type != OrderType.takeaway) {
        throw const OrderFailure('Sinyal kedatangan hanya untuk takeaway.');
      }
      if (order.arrived || order.status != OrderStatus.placed) {
        throw const OrderFailure('Dapur sudah menyiapkan pesanan ini.');
      }
      if (!location.isValid) throw const OrderFailure('Lokasi tidak valid.');
      final distance = Geofence.distanceMeters(Geofence.store, location);
      if (distance > Geofence.radiusMeters) {
        throw OrderFailure(
          'Anda masih ${distance.round()} m dari gerai. '
          'Dapur mulai menyiapkan saat Anda dalam radius '
          '${Geofence.radiusMeters.round()} m.',
        );
      }
      // Only a flag: kitchen staff move the order to Cooking themselves, so
      // unpaid spam orders cannot jump the kitchen queue.
      tx.update(_orders.doc(orderId), {
        'arrived': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return order.copyWith(arrived: true);
    }),
    'Kedatangan belum tersimpan. Silakan coba lagi.',
  );

  @override
  Future<void> restock(String ingredientId, int amount) async {
    if (amount < 1 || amount > 100) {
      throw const BowlFailure('Jumlah restok harus 1 sampai 100.');
    }
    try {
      await _ingredients.doc(ingredientId).update({
        'stock': FieldValue.increment(amount),
      });
    } on FirebaseException catch (error) {
      throw BowlFailure(
        error.code == 'not-found'
            ? 'Bahan tidak ditemukan.'
            : 'Restok gagal. Hanya staf dapur yang dapat menambah stok.',
      );
    }
  }
}
