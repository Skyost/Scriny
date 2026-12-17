import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('ExecutionLimits', () {
    const ExecutionLimits limits = ExecutionLimits(maxIterations: 3, maxCollectionLength: 2);
    Matcher exceeds(String limit) => throwsA(isA<ExecutionLimitException>().having((error) => error.limit, 'limit', limit));

    test('counts nested loops together and restores the counter after failure', () {
      Program program = ScrinyParser.parseProgram('i = 42; for (i in [1, 2]) { while (true) { break; } } return i;');
      expect(() => program.run(limits: limits), exceeds('maxIterations'));
      expect(program.evaluationContext.getIdentifierValue('i'), 42);
      expect(program.run(limits: const ExecutionLimits(maxIterations: 4)), 42);
      expect(program.run(), 42);
    });

    test('stops an empty infinite loop and resets the budget for every run', () {
      expect(() => ScrinyParser.parseProgram('while (true) {}').run(limits: limits), exceeds('maxIterations'));
      Program program = ScrinyParser.parseProgram('i = 0; while (i < 3) { i = i + 1; } return i;');
      expect(program.run(limits: limits), 3);
      expect(program.run(limits: limits), 3);
    });

    test('limits collection construction and growth', () {
      for (String source in ['range(100000)', 'range(5, 0, -1)', '[1, 2, 3]', '{1: 1, 2: 2, 3: 3}', '[1, 2] + [3]', '{1: 1, 2: 2} + {3: 3}', 'm = {1: 1, 2: 2}; m[3] = 3;']) {
        expect(() => ScrinyParser.parseProgram(source).run(limits: limits), exceeds('maxCollectionLength'), reason: source);
      }
      expect(ScrinyParser.parseProgram('m = {1: 1, 2: 2}; m[1] = 3; return m + {2: 4};').run(limits: limits), {1: 3, 2: 4});
    });

    test('checks collections supplied by the host', () {
      EvaluationContext context = EvaluationContext(
        constants: {
          'x': [
            [1, 2, 3],
          ],
        },
      );
      expect(() => ScrinyParser.parseProgram('x[0]', evaluationContext: context).run(limits: limits), exceeds('maxCollectionLength'));
    });

    test('allows empty collections and loops at zero and rejects negative limits', () {
      Program program = ScrinyParser.parseProgram('for (i in []) {} return [];');
      expect(program.run(limits: const ExecutionLimits(maxIterations: 0, maxCollectionLength: 0)), isEmpty);
      expect(() => program.run(limits: const ExecutionLimits(maxIterations: -1)), throwsArgumentError);
    });
  });
}
