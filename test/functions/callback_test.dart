import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('EvaluableFunction', () {
    EvaluationContext context = EvaluationContext(
      functions: [
        EvaluableFunction.unary('square', (num x) => x * x),
        EvaluableFunction.binary('repeat', (String text, int count) => text * count),
        EvaluableFunction.unary('empty', (Object? value) => value == null),
        EvaluableFunction.callback('count', (arguments) => arguments.length, minimumArguments: 1),
      ],
    );

    test('runs typed Dart callbacks', () {
      expect(Expression.parse('square(3)').evaluate(context), 9);
      expect(Expression.parse('repeat("a", 3)').evaluate(context), 'aaa');
      expect(Expression.parse('empty(null)').evaluate(context), isTrue);
      expect(Expression.parse('count(1, 2, 3)').evaluate(context), 3);
    });

    test('checks parameter types and counts before calling Dart', () {
      expect(() => Expression.parse('square("x")').evaluate(context), throwsA(isA<FunctionArgumentTypeException>()));
      expect(() => Expression.parse('repeat("x", false)').evaluate(context), throwsA(isA<FunctionArgumentTypeException>()));
      expect(() => Expression.parse('square(2, 3)').evaluate(context), throwsA(isA<WrongArgumentCountException>()));
      expect(() => Expression.parse('count()').evaluate(context), throwsA(isA<WrongArgumentCountException>()));
      expect(() => EvaluableFunction.callback('bad', (_) => null, minimumArguments: 2, maximumArguments: 1), throwsArgumentError);
    });
  });
}
