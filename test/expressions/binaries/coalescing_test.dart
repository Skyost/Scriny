import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('CoalescingExpression', () {
    test('only evaluates the fallback for null', () {
      expect(ScrinyParser.parseProgram('false ?? missing').run(), isFalse);
      expect(ScrinyParser.parseProgram('0 ?? missing').run(), 0);
      expect(ScrinyParser.parseProgram('{}["key"] ?? null ?? 42').run(), 42);
      expect(ScrinyParser.parseProgram('a = [1, 2]; b = delete a[0] ?? delete a[0]; return a;').run(), [2]);
      expect(() => ScrinyParser.parseProgram('missing ?? 0').run(), throwsA(isA<UnknownIdentifierException>()));
    });

    test('binds between logical or and conditionals and associates to the right', () {
      String source = 'x = false ?? true || false ? 1 : 2';
      Expression expression = Expression.parse(source);
      expect(expression.evaluate(EvaluationContext()), 2);
      expect(expression.toString(), source);
      expect((Expression.parse('a ?? b ?? c') as CoalescingExpression).right, isA<CoalescingExpression>());
      expect(Expression.parse('a ?? b').identifiers, {'a', 'b'});
    });
  });
}
