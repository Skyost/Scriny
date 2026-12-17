import 'package:scriny/src/expressions/evaluation_context.dart';
import 'package:scriny/src/parser.dart';
import 'package:scriny/src/renderer/expression.dart';

/// An expression that can be evaluated.
abstract class Expression {
  /// Creates a new expression instance.
  const Expression();

  /// Parses an expression from a string.
  factory Expression.parse(String expression, {ParserOptions options = const ParserOptions()}) => ScrinyParser.parseExpression(expression, options: options);

  /// Evaluates the value of the current expression.
  Object? evaluate(EvaluationContext evaluationContext);

  @override
  String toString({
    ExpressionRenderer renderer = const DefaultExpressionRenderer(),
  }) => renderer.renderExpression(this);
}
