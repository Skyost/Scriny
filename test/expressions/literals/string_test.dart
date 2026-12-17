import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('StringLiteral', () {
    test('parses asterisks and closing brackets as ordinary characters', () {
      for (String value in ['a*b', '[ok]', 'a[0] * b', '']) {
        Expression expression = ScrinyParser.parseExpression('"$value"');
        expect(expression.evaluate(EvaluationContext()), value);
      }
    });

    test('rejects an unterminated string', () {
      expect(() => ScrinyParser.parseExpression('"a*b'), throwsA(isA<ScrinyParseException>()));
    });
    test('evaluates to string', () {
      StringLiteral expression = const StringLiteral(value: 'hello');
      expect(expression.evaluate(EvaluationContext()), 'hello');
    });
    test('value is correct', () {
      StringLiteral expression = const StringLiteral(value: 'world');
      expect(expression.value, 'world');
    });
    test('equality', () {
      expect(const StringLiteral(value: 'a'), const StringLiteral(value: 'a'));
      expect(const StringLiteral(value: 'a'), isNot(const StringLiteral(value: 'b')));
    });
  });
}
