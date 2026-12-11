import 'package:donburix/features/auth/data/firebase_auth_gateway.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;

  setUp(() => db = FakeFirebaseFirestore());

  FirebaseAuthGateway gatewayFor(MockUser? user) => FirebaseAuthGateway(
    auth: MockFirebaseAuth(signedIn: user != null, mockUser: user),
    firestore: db,
  );

  test('maps the Google user to a Customer with a lowercased email', () {
    final gateway = gatewayFor(
      MockUser(uid: 'u1', email: 'Sari@Gmail.com', displayName: 'Sari W'),
    );
    expect(gateway.current?.name, 'Sari W');
    expect(gateway.current?.email, 'sari@gmail.com');
  });

  test('falls back to the email name when the account has no display name', () {
    final gateway = gatewayFor(MockUser(uid: 'u1', email: 'budi@gmail.com'));
    expect(gateway.current?.name, 'budi');
  });

  test('signed out: no customer and never staff', () async {
    final gateway = gatewayFor(null);
    expect(gateway.current, isNull);
    expect(await gateway.isStaff(), isFalse);
  });

  test('staff only when admins/{uid} exists', () async {
    final gateway = gatewayFor(MockUser(uid: 'u1', email: 'a@gmail.com'));
    expect(await gateway.isStaff(), isFalse);

    await db.doc('admins/u1').set({'role': 'staff'});
    expect(await gateway.isStaff(), isTrue);
  });

  test('signOut clears the current customer', () async {
    final gateway = gatewayFor(MockUser(uid: 'u1', email: 'a@gmail.com'));
    await gateway.signOut();
    expect(gateway.current, isNull);
  });
}
