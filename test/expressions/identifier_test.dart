import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('IdentifierExpression', () {
    test('retrieves assigned variable', () {
      EvaluationContext evaluationContext = EvaluationContext(constants: {'x': 42});
      Expression expression = ScrinyParser.parseExpression('x');
      expect(expression.evaluate(evaluationContext), 42);
    });

    test('distinguishes a null value from a missing identifier', () {
      EvaluationContext context = EvaluationContext();
      Expression expression = ScrinyParser.parseExpression('x');
      context.setIdentifierValue('x', null);
      expect(expression.evaluate(context), isNull);
      context.removeIdentifierValue('x');
      expect(() => expression.evaluate(context), throwsA(isA<UnknownIdentifierException>()));
    });

    test('skips the presence check for non-null values', () {
      _CountingContext context = _CountingContext();
      context.setIdentifierValue('x', false);
      Expression expression = ScrinyParser.parseExpression('x');
      expect(expression.evaluate(context), isFalse);
      expect(context.presenceChecks, 0);
    });
  });
}

class _CountingContext extends EvaluationContext {
  int presenceChecks = 0;

  @override
  bool hasIdentifierValue(String identifier) {
    presenceChecks++;
    return super.hasIdentifierValue(identifier);
  }
}
