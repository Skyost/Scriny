import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('NumberLiteral', () {
    test('evaluates to number', () {
      NumberLiteral expression = const NumberLiteral(value: 42);
      expect(expression.evaluate(EvaluationContext()), 42);
    });
    test('parses integer', () {
      NumberLiteral expression = NumberLiteral.parse('123');
      expect(expression.value, 123);
    });
    test('parses double', () {
      NumberLiteral expression = NumberLiteral.parse('3.14');
      expect(expression.value, 3.14);
    });
    test('parses scientific notation', () {
      expect(ScrinyParser.parseProgram('1.5e-2').run(), 0.015);
      expect(ScrinyParser.parseProgram('2E+3').run(), 2000);
      expect(ScrinyParser.parseProgram('4e2').run(), 400);
    });
    test('rejects incomplete exponents', () {
      for (String source in ['1e', '1e-', '1E+', '1e 2']) {
        expect(() => ScrinyParser.parseExpression(source), throwsA(isA<ScrinyParseException>()));
      }
    });
    test('equality', () {
      expect(const NumberLiteral(value: 1), const NumberLiteral(value: 1));
      expect(const NumberLiteral(value: 1), isNot(const NumberLiteral(value: 2)));
    });
  });
}
