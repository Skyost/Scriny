import 'package:scriny/src/execution_limits.dart';
import 'package:scriny/src/expressions/binaries/additives/group.dart';
import 'package:scriny/src/expressions/binaries/binary.dart';
import 'package:scriny/src/expressions/evaluation_context.dart';

/// Represents an addition expression.
class AdditionExpression extends BinaryExpression with InAdditiveGroup {
  /// The plus symbol.
  static const String plus = '+';

  /// Creates a new addition expression instance.
  const AdditionExpression({
    required super.left,
    required super.right,
  }) : super(
         symbol: plus,
       );

  @override
  Object evaluate(EvaluationContext evaluationContext) {
    Object? leftValue = left.evaluate(evaluationContext);
    Object? rightValue = right.evaluate(evaluationContext);
    if (leftValue is String? || rightValue is String?) {
      return leftValue.toString() + rightValue.toString();
    }
    if (leftValue is num && rightValue is num) {
      return leftValue + rightValue;
    }
    if (leftValue is List && rightValue is List) {
      ExecutionBudget.current?.checkLength(leftValue.length + rightValue.length);
      return [...leftValue, ...rightValue];
    }
    if (leftValue is Map && rightValue is Map) {
      ExecutionBudget? budget = ExecutionBudget.current;
      if (budget == null) {
        return {...leftValue, ...rightValue};
      }
      Map result = {...leftValue};
      for (MapEntry entry in rightValue.entries) {
        budget.checkInsertion(result, entry.key);
        result[entry.key] = entry.value;
      }
      return result;
    }
    throw ArgumentError('Cannot add these values : $leftValue and $rightValue.');
  }
}
