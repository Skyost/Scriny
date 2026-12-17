import 'package:scriny/src/execution_limits.dart';
import 'package:scriny/src/expressions/accesses/member_access.dart';
import 'package:scriny/src/expressions/evaluation_context.dart';
import 'package:scriny/src/expressions/identifier.dart';
import 'package:scriny/src/expressions/unaries/unary.dart';

/// A statement that unassigns a variable.
class DeleteExpression extends UnaryExpression {
  /// The delete keyword.
  static const String delete = 'delete';

  /// Creates a new delete statement instance.
  const DeleteExpression({
    required super.operand,
  }) : super(
         operator: delete,
       );

  @override
  Object? evaluate(EvaluationContext evaluationContext) {
    // Check the returned value before removing it from the context or collection.
    ExecutionBudget? budget = ExecutionBudget.current;
    if (operand is IdentifierExpression) {
      String identifier = (operand as IdentifierExpression).identifier;
      budget?.checkValue(evaluationContext.getIdentifierValue(identifier));
      return evaluationContext.removeIdentifierValue(identifier);
    }
    if (operand is MemberAccessExpression) {
      MemberAccessExpression memberAccessExpression = operand as MemberAccessExpression;

      Object? collection = memberAccessExpression.object.evaluate(evaluationContext);
      Object? member = memberAccessExpression.member.evaluate(evaluationContext);
      if (collection is List) {
        if (member is int) {
          budget?.checkValue(collection[member]);
          return collection.removeAt(member);
        }
        return collection.remove(member);
      }
      if (collection is Map) {
        budget?.checkValue(collection[member]);
        return collection.remove(member);
      }
    }
    return null;
  }
}
