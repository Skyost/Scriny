import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('Compound assignments', () {
    test('reuse arithmetic operators and return the assigned value', () {
      Map<String, num> results = {'+=': 10, '-=': 4, '*=': 21, '/=': 7 / 3, '~/=': 2, '%=': 1, '^=': 343};
      for (MapEntry<String, num> entry in results.entries) {
        String source = 'x = 7; return x ${entry.key} 3;';
        Program program = ScrinyParser.parseProgram(source);
        expect(program.run(), entry.value, reason: source);
        expect(program.evaluationContext.getIdentifierValue('x'), entry.value);
        expect(ScrinyParser.parseProgram(program.toString()).run(), entry.value);
      }
      expect(ScrinyParser.parseProgram('a = 1; b = 2; a += b *= 3; return [a, b];').run(), [7, 6]);
      expect(ScrinyParser.parseProgram('a = "Hi"; a += "!"; return a;').run(), 'Hi!');
    });

    test('evaluates the collection, key and right side once in order', () {
      Program program = ScrinyParser.parseProgram('items = [[2], [4]]; i = -1; (delete items[0])[i += 1] += (i += 1); return [items, i];');
      expect(program.run(), [
        [
          [4],
        ],
        1,
      ]);
      expect(ScrinyParser.parseProgram('a = [2]; a[0] += (a[0] = 3); return a;').run(), [5]);
      expect(ScrinyParser.parseProgram('a = {"x": 2}; a["x"] ^= 3; return a["x"];').run(), 8);
    });

    test('assigns only to null values with ??=', () {
      expect(ScrinyParser.parseProgram('x = null; x ??= 0; x ??= missing; return x;').run(), 0);
      expect(ScrinyParser.parseProgram('m = {}; m["x"] ??= false; return m["x"] ??= missing;').run(), isFalse);
      expect(ScrinyParser.parseProgram('pi ??= missing').run(), isA<num>());
      expect(() => ScrinyParser.parseProgram('missing ??= 1').run(), throwsA(isA<UnknownIdentifierException>()));
    });

    test('respects constants, collection limits and parser restrictions', () {
      expect(() => ScrinyParser.parseProgram('pi += 1').run(), throwsArgumentError);
      for (String source in ['m = {0: 0}; m[1] ??= 1;', 'a = [1]; a += [2];']) {
        expect(() => ScrinyParser.parseProgram(source).run(limits: const ExecutionLimits(maxCollectionLength: 1)), throwsA(isA<ExecutionLimitException>()));
      }
      for (String symbol in AssignmentExpression.operators) {
        expect(() => Expression.parse('a $symbol b', options: const ParserOptions.readOnly()), throwsA(isA<ScrinyParseException>()), reason: symbol);
      }
      ExpressionAnalysis analysis = Expression.parse('a += b').analyze();
      expect(analysis.identifiers, {'a', 'b'});
      expect(analysis.hasAssignments, isTrue);
    });
  });
}
