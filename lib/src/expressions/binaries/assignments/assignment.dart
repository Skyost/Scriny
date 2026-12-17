import 'package:scriny/src/execution_limits.dart';
import 'package:scriny/src/expressions/accesses/member_access.dart';
import 'package:scriny/src/expressions/binaries/additives/addition.dart';
import 'package:scriny/src/expressions/binaries/additives/subtraction.dart';
import 'package:scriny/src/expressions/binaries/assignments/group.dart';
import 'package:scriny/src/expressions/binaries/binary.dart';
import 'package:scriny/src/expressions/binaries/exponentiations/exponentiation.dart';
import 'package:scriny/src/expressions/binaries/multiplicatives/division.dart';
import 'package:scriny/src/expressions/binaries/multiplicatives/integer_division.dart';
import 'package:scriny/src/expressions/binaries/multiplicatives/multiplication.dart';
import 'package:scriny/src/expressions/binaries/multiplicatives/remainder.dart';
import 'package:scriny/src/expressions/evaluation_context.dart';
import 'package:scriny/src/expressions/expression.dart';
import 'package:scriny/src/expressions/identifier.dart';
import 'package:scriny/src/expressions/literals/literal.dart';

typedef _Operation = BinaryExpression Function({required Expression left, required Expression right});

/// Assigns a value to a variable or a collection element.
class AssignmentExpression extends BinaryExpression with InAssignmentGroup {
  /// The character used to assign a value to a variable.
  static const String assign = '=';

  /// Assigns a value only if the existing value is null.
  static const String assignIfNull = '??=';

  static const Map<String, _Operation> _operations = {
    '+=': AdditionExpression.new,
    '-=': SubtractionExpression.new,
    '*=': MultiplicationExpression.new,
    '/=': DivisionExpression.new,
    '~/=': IntegerDivisionExpression.new,
    '%=': RemainderExpression.new,
    '^=': ExponentiationExpression.new,
  };

  /// All supported assignment symbols.
  static Iterable<String> get operators => [assign, assignIfNull, ..._operations.keys];

  /// Creates a new assignment expression instance.
  const AssignmentExpression({
    required super.left,
    required super.right,
    super.symbol = assign,
  });

  @override
  Object? evaluate(EvaluationContext evaluationContext) {
    Expression target = left;
    if (target is IdentifierExpression) {
      Object? previous = symbol == assign ? null : target.evaluate(evaluationContext);
      if (symbol == assignIfNull && previous != null) {
        return previous;
      }
      Object? value = _evaluateValue(previous, evaluationContext);
      evaluationContext.setIdentifierValue(target.identifier, value);
      return value;
    }
    if (target is MemberAccessExpression) {
      // Preserve the evaluation order of plain assignments. Compound assignments
      // resolve the target and read its value once before evaluating the right side.
      Object? value = symbol == assign ? right.evaluate(evaluationContext) : null;
      Object? object = target.object.evaluate(evaluationContext);
      Object? member = target.member.evaluate(evaluationContext);
      if (object is List) {
        if (member is! int) {
          throw ArgumentError('Index must be an integer.');
        }
      } else if (object is! Map) {
        throw ArgumentError('Assignment with [] must be used on a list or a map.');
      }
      if (symbol != assign) {
        Object? previous = object is List ? object[member as int] : (object as Map)[member];
        ExecutionBudget.current?.checkValue(previous);
        if (symbol == assignIfNull && previous != null) {
          return previous;
        }
        value = _evaluateValue(previous, evaluationContext);
      }
      if (object is List) {
        object[member as int] = value;
      } else {
        Map map = object as Map;
        ExecutionBudget.current?.checkInsertion(map, member);
        map[member] = value;
      }
      return value;
    }
    throw ArgumentError('Invalid assignment. Left must be either a member access or an identifier.');
  }

  Object? _evaluateValue(Object? previous, EvaluationContext evaluationContext) {
    if (symbol == assign || symbol == assignIfNull) {
      return right.evaluate(evaluationContext);
    }
    _Operation? operation = _operations[symbol];
    if (operation == null) {
      throw ArgumentError('Unknown assignment operator $symbol.');
    }
    return operation(
      left: Literal(value: previous),
      right: right,
    ).evaluate(evaluationContext);
  }
}
