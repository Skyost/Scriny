import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('ForStatement', () {
    test('visits the initial map keys in insertion order even if the body modifies the map', () {
      Program program = ScrinyParser.parseProgram('''m = {"b": 2, "a": 1};
keys = [];
for (key in m) {
  keys = keys + [key];
  delete m[key];
  m["c"] = 3;
}
return [keys, m];''');
      expect(program.run(), [
        ['b', 'a'],
        {'c': 3},
      ]);
      expect(program.evaluationContext.hasIdentifierValue('key'), isFalse);
    });
    test('restores a map key variable and counts each iteration', () {
      Program program = ScrinyParser.parseProgram('k = 3; for (k in {1: true, 2: false}) { if (k == 2) { return k; } }');
      expect(program.run(), 2);
      expect(program.evaluationContext.getIdentifierValue('k'), 3);
      expect(() => program.run(limits: const ExecutionLimits(maxIterations: 1)), throwsA(isA<ExecutionLimitException>()));
      expect(program.evaluationContext.getIdentifierValue('k'), 3);
    });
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
