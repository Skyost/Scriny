import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('ForStatement', () {
    test('sums list elements', () {
      Program program = ScrinyParser.parseProgram('''sum = 0;
for (x in [1, 2, 3]) {
  sum = sum + x;
}
return sum;''');
      expect(program.run(), 6);
    });
    test('restores an existing variable when the loop body throws', () {
      Program program = ScrinyParser.parseProgram('i = 99; for (i in [1, 2]) { missing; }');
      expect(program.run, throwsA(isA<UnknownIdentifierException>()));
      expect(program.evaluationContext.getIdentifierValue('i'), 99);
    });
    test('removes a temporary variable when the loop body throws', () {
      Program program = ScrinyParser.parseProgram('for (i in [1, 2]) { missing; }');
      expect(program.run, throwsA(isA<UnknownIdentifierException>()));
      expect(program.evaluationContext.hasIdentifierValue('i'), isFalse);
    });
    test('restores an existing null variable on return', () {
      Program program = ScrinyParser.parseProgram('i = null; for (i in [1, 2]) { return i; }');
      expect(program.run(), 1);
      expect(program.evaluationContext.hasIdentifierValue('i'), isTrue);
      expect(program.evaluationContext.getIdentifierValue('i'), isNull);
    });
    test('does not reassign the identifier for an empty collection', () {
      Program program = ScrinyParser.parseProgram('for (pi in []) {}');
      expect(program.run(), isNull);
    });
  });
}
