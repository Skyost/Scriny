import 'dart:math';

import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('FunctionGroups', () {
    EvaluationContext buildContext() => EvaluationContext(
      functions: [
        ...EvaluationContext.defaultFunctions,
        ...FunctionGroups.all(generator: Random(42)),
      ],
    );
    Object? evaluate(String source) => Expression.parse(source).evaluate(buildContext());

    test('can be enabled independently without changing the defaults', () {
      EvaluationContext context = EvaluationContext();
      for (EvaluableFunction function in FunctionGroups.all()) {
        expect(context.hasIdentifierValue(function.identifier), isFalse);
      }
      context = EvaluationContext(functions: FunctionGroups.statistics);
      expect(Expression.parse('sum([2, 3])').evaluate(context), 5);
      expect(context.hasIdentifierValue('gcd'), isFalse);
      expect(evaluate('sqrt(factorial(3) + 3)'), 3);
    });

    test('evaluates arithmetic functions', () {
      expect(evaluate('gcd(-6, 9)'), 3);
      expect(evaluate('lcm(6, -9)'), 18);
      expect(evaluate('lcm(0, 0)'), 0);
      expect(evaluate('factorial(0)'), 1);
      expect(evaluate('factorial(21)'), closeTo(5.109094217170944e19, 1e5));
      expect(() => evaluate('factorial(-1)'), throwsRangeError);
      expect(() => evaluate('factorial(171)'), throwsRangeError);
      expect(evaluate('log10(100)'), closeTo(2, 1e-10));
      expect(evaluate('log2(8)'), closeTo(3, 1e-10));
      expect(evaluate('clamp(10, -1, 2)'), 2);
    });

    test('aggregates lists of numbers', () {
      expect(evaluate('sum([])'), 0);
      expect(evaluate('sum([2, -3, 1.5])'), 0.5);
      expect(evaluate('mean([2, 3])'), 2.5);
      expect(evaluate('median([3, 4, 1])'), 3);
      expect(evaluate('median([3, 4, 1, 2])'), 2.5);
      expect(() => evaluate('mean([])'), throwsArgumentError);
      expect(() => evaluate('median([])'), throwsArgumentError);
      expect(() => evaluate('sum(["x"])'), throwsA(isA<FunctionArgumentTypeException>()));
    });

    test('copies collections and preserves map order', () {
      EvaluationContext context = buildContext()..setIdentifierValue('items', [3, 1, 2]);
      expect(Expression.parse('sort(items)').evaluate(context), [1, 2, 3]);
      expect(Expression.parse('reverse(items)').evaluate(context), [2, 1, 3]);
      expect(Expression.parse('shuffle(items)').evaluate(context), unorderedEquals([1, 2, 3]));
      expect(context.getIdentifierValue('items'), [3, 1, 2]);
      expect(evaluate('sort(["b", "a"])'), ['a', 'b']);
      expect(() => evaluate('sort([1, "a"])'), throwsArgumentError);
      expect(evaluate('slice([0, 1, 2], 1)'), [1, 2]);
      expect(evaluate('slice("hello", 1, 3)'), 'el');
      expect(evaluate('keys({"b": 1, "a": 2})'), ['b', 'a']);
      expect(evaluate('values({"b": 1, "a": 2})'), [1, 2]);
    });

    test('handles strings and enforces the collection limit when splitting', () {
      expect(evaluate('join(split("a.b.c", "."), "-")'), 'a-b-c');
      expect(evaluate('lower(trim(" A B "))'), 'a b');
      expect(evaluate('upper(replace("abac", "a", "x"))'), 'XBXC');
      Program program = ScrinyParser.parseProgram('split("a,b,c", ",")', evaluationContext: buildContext());
      expect(() => program.run(limits: const ExecutionLimits(maxCollectionLength: 2)), throwsA(isA<ExecutionLimitException>()));
    });

    test('converts primitive values', () {
      expect(evaluate('int("-4")'), -4);
      expect(evaluate('int(3.2)'), 3);
      expect(evaluate('double("2.5")'), 2.5);
      expect(evaluate('string(null)'), 'null');
      expect(evaluate('bool("TRUE")'), isTrue);
      expect(evaluate('bool(0)'), isFalse);
      expect(() => evaluate('bool(2)'), throwsArgumentError);
    });

    test('uses the injected random generator, inclusive bounds and exclusions', () {
      String source = '[random(), randint(-2, 2), choice(["a", "b"]), shuffle(range(5))]';
      expect(evaluate(source), evaluate(source));
      expect(evaluate('random()'), Random(42).nextDouble());
      expect(evaluate('randint(1, 3, [0, 1, 1, 3, 4])'), 2);
      expect(evaluate('randint(2, 3, [2])'), 3);
      expect(evaluate('randint(-1, -1)'), -1);
      expect(() => evaluate('randint(2, 1)'), throwsArgumentError);
      expect(() => evaluate('randint(1, 2, [1, 2])'), throwsArgumentError);
      expect(() => evaluate('choice([])'), throwsArgumentError);
    });
  });
}
