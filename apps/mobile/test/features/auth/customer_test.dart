import 'package:donburix/features/auth/domain/customer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Customer.validateName', () {
    const emptyMessage = 'Nama wajib diisi.';
    const tooLongMessage = 'Nama maksimal 40 karakter.';

    for (final (label, input, expected) in [
      ('null dianggap kosong', null, emptyMessage),
      ('string kosong', '', emptyMessage),
      ('hanya spasi', '     ', emptyMessage),
      ('hanya tab dan baris baru', '\t\n ', emptyMessage),
      ('satu karakter (batas bawah)', 'A', null),
      ('39 karakter (maks-1)', 'A' * 39, null),
      ('40 karakter (batas atas)', 'A' * 40, null),
      ('41 karakter (maks+1)', 'A' * 41, tooLongMessage),
      (
        '40 karakter diapit spasi dihitung setelah trim',
        '  ${'A' * 40}  ',
        null,
      ),
      ('huruf beraksen unicode 40 karakter', 'é' * 40, null),
      ('huruf beraksen unicode 41 karakter', 'é' * 41, tooLongMessage),
      ('nama dengan spasi di tengah', 'Siti Nurhaliza', null),
      ('emoji dihitung satu karakter, 40 emoji', '😀' * 40, null),
      ('emoji dihitung satu karakter, 41 emoji', '😀' * 41, tooLongMessage),
    ]) {
      test('$label -> ${expected ?? 'valid'}', () {
        expect(Customer.validateName(input), expected);
      });
    }
  });

  group('Customer.validateEmail', () {
    const emptyMessage = 'Email wajib diisi.';
    const tooLongMessage = 'Email maksimal 254 karakter.';
    const formatMessage = 'Format email tidak valid.';
    String emailOfLength(int length) => '${'a' * (length - 9)}@mail.com';

    for (final (label, input, expected) in [
      ('null dianggap kosong', null, emptyMessage),
      ('string kosong', '', emptyMessage),
      ('hanya spasi', '   ', emptyMessage),
      ('email standar', 'budi@mail.com', null),
      ('email diapit spasi tetap valid setelah trim', '  budi@mail.com ', null),
      ('domain bertingkat', 'budi@mail.co.id', null),
      ('email terpendek a@b.c', 'a@b.c', null),
      ('tanpa @', 'budimail.com', formatMessage),
      ('tanpa titik di domain', 'budi@mail', formatMessage),
      ('tanpa bagian lokal', '@mail.com', formatMessage),
      ('dua @', 'budi@@mail.com', formatMessage),
      ('spasi di tengah', 'bu di@mail.com', formatMessage),
      ('titik di akhir tanpa TLD', 'budi@mail.', formatMessage),
      ('titik ganda di domain', 'budi@mail..com', formatMessage),
      ('domain diawali titik', 'budi@.mail.com', formatMessage),
      ('253 karakter (maks-1)', emailOfLength(253), null),
      ('254 karakter (batas atas)', emailOfLength(254), null),
      (
        '255 karakter (maks+1) ditolak sebelum cek format',
        emailOfLength(255),
        tooLongMessage,
      ),
    ]) {
      test('$label -> ${expected ?? 'valid'}', () {
        expect(Customer.validateEmail(input), expected);
      });
    }
  });

  group('Customer JSON', () {
    test('toJson hanya berisi nama dan email', () {
      const customer = Customer(name: 'Budi', email: 'budi@mail.com');

      expect(customer.toJson(), {'name': 'Budi', 'email': 'budi@mail.com'});
    });

    test('fromJson(toJson) mengembalikan nilai yang sama', () {
      const original = Customer(name: 'Siti Ñúñez', email: 'siti@mail.co.id');

      final restored = Customer.fromJson(original.toJson());

      expect(restored.name, original.name);
      expect(restored.email, original.email);
    });

    test('fromJson tanpa email melempar error, bukan diam-diam kosong', () {
      expect(
        () => Customer.fromJson({'name': 'Budi'}),
        throwsA(isA<TypeError>()),
      );
    });

    test('fromJson dengan tipe salah melempar error', () {
      expect(
        () => Customer.fromJson({'name': 42, 'email': 'budi@mail.com'}),
        throwsA(isA<TypeError>()),
      );
    });
  });
}
