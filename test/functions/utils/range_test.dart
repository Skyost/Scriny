import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('RangeFunction', () {
    test('range(stop)', () {
      Expression expression = ScrinyParser.parseExpression('range(3)');
      expect(expression.evaluate(EvaluationContext()), [0, 1, 2]);
    });
    test('range(start, stop)', () {
      Expression expression = ScrinyParser.parseExpression('range(1, 4)');
      expect(expression.evaluate(EvaluationContext()), [1, 2, 3]);
    });
    test('range(start, stop, step)', () {
      Expression expression = ScrinyParser.parseExpression('range(1, 5, 2)');
      expect(expression.evaluate(EvaluationContext()), [1, 3]);
    });
    test('supports negative and fractional steps', () {
      expect(ScrinyParser.parseProgram('range(2, 0, -0.5)').run(), [2, 1.5, 1, 0.5]);
      expect(ScrinyParser.parseProgram('range(2, 0, 1)').run(), isEmpty);
      expect(ScrinyParser.parseProgram('range(0, 2, -1)').run(), isEmpty);
    });
    test('rejects a zero step', () {
      expect(ScrinyParser.parseProgram('range(1, 2, 0)').run, throwsArgumentError);
    });
    test('rejects steps too small to change the current value', () {
      expect(ScrinyParser.parseProgram('range(1, 2, 0.00000000000000001)').run, throwsArgumentError);
      expect(ScrinyParser.parseProgram('range(2, 1, -0.00000000000000001)').run, throwsArgumentError);
    });
    test('rejects non-finite arguments', () {
      expect(ScrinyParser.parseProgram('range(1 / 0)').run, throwsArgumentError);
      expect(ScrinyParser.parseProgram('range(-1 / 0, 1)').run, throwsArgumentError);
      expect(ScrinyParser.parseProgram('range(1, 2, 0 / 0)').run, throwsArgumentError);
    });
    test('throws on too few arguments', () {
      Expression expression = ScrinyParser.parseExpression('range()');
      expect(() => expression.evaluate(EvaluationContext()), throwsA(isA<WrongArgumentCountException>()));
    });
    test('throws on too many arguments', () {
      Expression expression = ScrinyParser.parseExpression('range(1, 2, 3, 4)');
      expect(() => expression.evaluate(EvaluationContext()), throwsA(isA<WrongArgumentCountException>()));
    });
  });
}
