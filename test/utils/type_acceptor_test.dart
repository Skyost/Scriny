import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('ListTypeAcceptor', () {
    const ListTypeAcceptor<num> acceptor = ListTypeAcceptor<num>();

    test('accepts lists of a compatible type', () {
      expect(acceptor.accept(<int>[1, 2]), isTrue);
      expect(acceptor.accept(<num>[1, 2.5]), isTrue);
    });

    test('checks the elements of loosely typed lists', () {
      expect(acceptor.accept(<Object?>[1, 2.5]), isTrue);
      expect(acceptor.accept(<Object?>[1, '2']), isFalse);
      expect(acceptor.accept(<Object?>[1, null]), isFalse);
      expect(acceptor.accept(<Object?>[]), isTrue);
      expect(acceptor.accept(null), isFalse);
    });
  });

  group('MapTypeAcceptor', () {
    const MapTypeAcceptor<String, num> acceptor = MapTypeAcceptor<String, num>();

    test('accepts maps of a compatible type', () {
      expect(acceptor.accept(<String, int>{'a': 1}), isTrue);
      expect(acceptor.accept(<String, num>{'a': 2.5}), isTrue);
    });

    test('checks both keys and values of loosely typed maps', () {
      expect(acceptor.accept(<Object?, Object?>{'a': 1}), isTrue);
      expect(acceptor.accept(<Object?, Object?>{1: 2}), isFalse);
      expect(acceptor.accept(<Object?, Object?>{'a': null}), isFalse);
      expect(acceptor.accept(<Object?, Object?>{}), isTrue);
      expect(acceptor.accept(null), isFalse);
    });
  });
}
