import 'package:scriny/src/execution_limits.dart';
import 'package:scriny/src/expressions/evaluation_context.dart';
import 'package:scriny/src/parser.dart';
import 'package:scriny/src/renderer/statement.dart';
import 'package:scriny/src/statements/controls/keywords/return.dart';
import 'package:scriny/src/statements/statement.dart';

/// Represents a runnable program.
class Program {
  /// The list of statements.
  final List<Statement> statements;

  /// The evaluation context.
  final EvaluationContext evaluationContext;

  /// Creates a new algorithm instance.
  Program({
    this.statements = const [],
    EvaluationContext? evaluationContext,
  }) : evaluationContext = evaluationContext ?? EvaluationContext();

  /// Parses an algorithm from a string.
  factory Program.parse(
    String algorithm, {
    ParserOptions options = const ParserOptions(),
    EvaluationContext? evaluationContext,
  }) => Program(
    statements: ScrinyParser.parseStatements(algorithm, options: options),
    evaluationContext: evaluationContext,
  );

  /// Runs the algorithm.
  Object? run({ExecutionLimits? limits}) => limits == null ? _run() : ExecutionBudget.run(limits, _run);

  Object? _run() {
    RunResult? result = statements.run(evaluationContext);
    return result is ReturnResult ? result.value : null;
  }

  @override
  String toString({
    StatementRenderer renderer = const DefaultStatementRenderer(),
  }) => renderer.renderBlock(statements);
}

/// Allows to run the list of statements.
extension RunExtension on List<Statement> {
  /// Runs the current list of statements.
  RunResult? run(EvaluationContext context) {
    for (Statement statement in this) {
      RunResult? result = statement.run(context);
      if (result != null) {
        return result;
      }
    }
    return null;
  }
}
