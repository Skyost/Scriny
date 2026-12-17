import 'package:scriny/src/expressions/binaries/binary.dart';
import 'package:scriny/src/expressions/evaluation_context.dart';

/// Returns the first non-null operand.
class CoalescingExpression extends BinaryExpression {
  /// The null-coalescing operator.
  static const String coalesce = '??';

  /// Creates a new coalescing expression instance.
  const CoalescingExpression({
    required super.left,
    required super.right,
  }) : super(
         symbol: coalesce,
       );

  @override
  Object? evaluate(EvaluationContext evaluationContext) => left.evaluate(evaluationContext) ?? right.evaluate(evaluationContext);
}
