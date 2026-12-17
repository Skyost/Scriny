import 'package:scriny/src/expressions/evaluation_context.dart';
import 'package:scriny/src/expressions/expression.dart';
import 'package:scriny/src/utils/utils.dart';

/// A string containing embedded expressions.
class InterpolatedStringExpression extends Expression {
  /// Literal strings and expressions in source order.
  final List<Object> parts;

  /// Creates a new interpolated string expression instance.
  InterpolatedStringExpression({
    required List<Object> parts,
  }) : assert(parts.every((part) => part is String || part is Expression)),
       parts = List.unmodifiable(parts);

  @override
  String evaluate(EvaluationContext evaluationContext) {
    StringBuffer result = StringBuffer();
    for (Object part in parts) {
      result.write(part is Expression ? part.evaluate(evaluationContext) : part);
    }
    return result.toString();
  }

  @override
  bool operator ==(Object other) => identical(this, other) || other is InterpolatedStringExpression && equalsDeep(parts, other.parts);

  @override
  int get hashCode => Object.hashAll(parts);
}
