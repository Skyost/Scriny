import 'package:scriny/src/execution_limits.dart';
import 'package:scriny/src/expressions/evaluation_context.dart';
import 'package:scriny/src/expressions/expression.dart';
import 'package:scriny/src/expressions/identifier.dart';
import 'package:scriny/src/functions/function.dart';
import 'package:scriny/src/utils/utils.dart';

/// An expression that calls a function.
class FunctionCallExpression extends Expression {
  /// The callee.
  final Expression callee;

  /// The arguments of the function.
  final List<Expression> arguments;

  /// Rejects aliases when parsing with a function allowlist.
  final bool requireMatchingIdentifier;

  /// Creates a new function call expression instance.
  const FunctionCallExpression({
    required this.callee,
    this.arguments = const [],
    this.requireMatchingIdentifier = false,
  });

  @override
  Object? evaluate(EvaluationContext evaluationContext) {
    Object? function = callee.evaluate(evaluationContext);
    if (function is! EvaluableFunction) {
      throw ArgumentError('Evaluation of $callee does not return a function ($function).');
    }
    if (requireMatchingIdentifier && (callee is! IdentifierExpression || function.identifier != (callee as IdentifierExpression).identifier)) {
      throw ArgumentError('Function aliases are disabled for restricted calls.');
    }
    Object? result = function.evaluateAndRun(arguments, evaluationContext);
    ExecutionBudget.current?.checkValue(result);
    return result;
  }

  @override
  bool operator ==(Object other) {
    if (other is! FunctionCallExpression) {
      return super == other;
    }
    return identical(this, other) || (requireMatchingIdentifier == other.requireMatchingIdentifier && callee == other.callee && equalsDeep(arguments, other.arguments));
  }

  @override
  int get hashCode => Object.hash(callee, Object.hashAll(arguments), requireMatchingIdentifier);
}
