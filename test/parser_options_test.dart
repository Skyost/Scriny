import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('ParserOptions', () {
    const ParserOptions readOnly = ParserOptions.readOnly(allowedFunctions: {'sqrt'});
    test('allows arithmetic, comparisons and trusted calls', () {
      expect(ScrinyParser.parseProgram('sqrt(9) == 3 ? 5 : 6', options: readOnly).run(), 5);
      expect(Expression.parse('sqrt(4)', options: readOnly).evaluate(EvaluationContext()), 2);
    });

    test('rejects mutations and calls even inside nested or skipped branches', () {
      for (String source in ['a = 1', 'a[0] = 2', 'false && (x = true)', 'true ? 1 : delete a', '{"a": print(1)}', 'sqrt(delete a)', '[sqrt][0](4)', '(sqrt)(4)', 'sqrt(4)()', 'return 1;']) {
        expect(() => ScrinyParser.parseProgram(source, options: readOnly), throwsA(isA<ScrinyParseException>()), reason: source);
      }
      expect(ScrinyParser.tryParseProgram('print(1)', options: readOnly), isNull);
      expect(() => ScrinyParser.parseStatements('return 1;', options: readOnly), throwsA(isA<ScrinyParseException>()));
      expect(() => Expression.parse('abs(1)', options: const ParserOptions.readOnly()), throwsA(isA<ScrinyParseException>()));
    });

    test('does not allow a disallowed function to be called via an alias', () {
      EvaluationContext context = EvaluationContext(constants: {'sqrt': const PrintFunction()});
      Expression expression = Expression.parse('sqrt(4)', options: readOnly);
      expect(() => expression.evaluate(context), throwsArgumentError);
    });

    test('keeps independent settings for each grammar', () {
      const ParserOptions noWrites = ParserOptions(allowAssignments: false);
      const ParserOptions noDelete = ParserOptions(allowDelete: false);
      expect(() => Program.parse('if (true) { x = 1; }', options: noWrites), throwsA(isA<ScrinyParseException>()));
      expect(() => Expression.parse('delete x', options: noDelete), throwsA(isA<ScrinyParseException>()));
      expect(Expression.parse('delete x', options: noWrites), isA<DeleteExpression>());
      expect(ScrinyParser.parseProgram('a = 1; return a;', options: noDelete).run(), 1);
      expect(ScrinyParser.parseProgram('f = sqrt; return f(4);').run(), 2);
    });
  });
}
