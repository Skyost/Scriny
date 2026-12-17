import 'dart:math' as math;

import 'package:scriny/scriny.dart';

/// Inspect a formula and run a script with a custom evaluation context.
void main() {
  EvaluationContext context = EvaluationContext(
    functions: [
      ...EvaluationContext.defaultFunctions,
      ...FunctionGroups.random(math.Random(42)),
      EvaluableFunction.unary('square', (num x) => x * x),
    ],
    constants: {
      ...EvaluationContext.defaultConstants,
      'excludes': [0, 2, 4, 6, 8, 10],
    },
  );

  // Inspect the formula before supplying its inputs.
  Expression formula = Expression.parse(
    'sqrt(square(a) + square(b))',
    options: const ParserOptions.readOnly(allowedFunctions: {'sqrt', 'square'}),
  );
  ExpressionAnalysis analysis = formula.analyze();
  print(analysis.missingIdentifiers(context));
  context.setIdentifierValue('a', 3);
  context.setIdentifierValue('b', 4);
  print(formula.evaluate(context));

  // Generate an odd number for each player and sum the scores.
  Program program = ScrinyParser.parseProgram(
    r'''scores = {"Ada": null, "Lin": null};
total = 0;
for (name in scores) {
  scores[name] ??= randint(0, 10, excludes);
  total += scores[name];
  print("${name} scored ${scores[name]}");
}
return total;''',
    evaluationContext: context,
  );
  Object? total = program.run(
    limits: const ExecutionLimits(maxIterations: 10, maxCollectionLength: 100),
  );
  print('Total score is $total.');
}
