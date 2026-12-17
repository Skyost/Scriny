import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('EvaluationContext', () {
    test('returns the previous value on reassignment', () {
      EvaluationContext context = EvaluationContext();
      expect(context.setIdentifierValue('x', 1), isNull);
      expect(context.setIdentifierValue('x', null), 1);
      expect(context.setIdentifierValue('x', 2), isNull);
      expect(context.getIdentifierValue('x'), 2);
    });

    test('validates new values even for existing identifiers', () {
      EvaluationContext context = EvaluationContext();
      context.setIdentifierValue('x', 1);
      expect(() => context.setIdentifierValue('x', Object()), throwsArgumentError);
      expect(context.getIdentifierValue('x'), 1);
    });

    test('protects constants even when their value is null', () {
      EvaluationContext context = EvaluationContext();
      context.setIdentifierValue('x', null, constant: true);
      expect(() => context.setIdentifierValue('x', 1), throwsArgumentError);
      expect(context.getIdentifierValue('x'), isNull);
    });
  });
}
