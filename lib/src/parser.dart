import 'package:petitparser/debug.dart';
import 'package:petitparser/petitparser.dart';
import 'package:scriny/src/exceptions/exceptions.dart';
import 'package:scriny/src/expressions/expressions.dart';
import 'package:scriny/src/program.dart';
import 'package:scriny/src/statements/statements.dart';
import 'package:scriny/src/utils/utils.dart';

/// A parser for expressions and statements.
class ScrinyParser {
  /// Reserved keywords that cannot be used as identifiers.
  static const Set<String> reservedKeywords = {
    NullLiteral.keyword,
    BooleanLiteral.trueKeyword,
    BooleanLiteral.falseKeyword,
    WhileStatement.keyword,
    ReturnStatement.keyword,
    ContinueStatement.keyword,
    BreakStatement.keyword,
    ForStatement.keyword,
    ForStatement.identifierSeparator,
    IfStatement.ifKeyword,
    IfStatement.elseKeyword,
    DeleteExpression.delete,
  };

  /// Checks if an identifier is valid.
  static bool isValidIdentifier(String identifier) => _identifier.end().accept(identifier);

  /// Parses an expression from a string.
  static Expression parseExpression(String expression) => _parse(
    parser: _expressionParser.end(),
    source: expression,
  );

  /// Parses a list of statements from a string.
  static List<Statement> parseStatements(String statements) => _parse(
    parser: _statementListParser.end(),
    source: statements,
  );

  /// Parses an expression or a list of statements without executing it.
  static Program parseProgram(
    String expressionOrStatement, {
    EvaluationContext? evaluationContext,
  }) {
    evaluationContext ??= EvaluationContext();
    Result<Expression> parseExpressionResult = _expressionParser.end().parse(
      expressionOrStatement,
    );
    if (parseExpressionResult is Success) {
      return Program(
        statements: [
          ReturnStatement(value: parseExpressionResult.value),
        ],
        evaluationContext: evaluationContext,
      );
    }
    Result<List<Statement>> parseStatementsResult = _statementListParser.end().parse(expressionOrStatement);
    if (parseStatementsResult is Success) {
      List<Statement> statements = parseStatementsResult.value;
      return Program(
        statements: statements,
        evaluationContext: evaluationContext,
      );
    }
    throw _diagnose(expressionOrStatement, _statementListParser.end(), parseStatementsResult as Failure);
  }

  /// Parses an expression or a list of statements, returning null on failure.
  static Program? tryParseProgram(
    String expressionOrStatement, {
    EvaluationContext? evaluationContext,
    bool printErrors = false,
  }) {
    try {
      return parseProgram(
        expressionOrStatement,
        evaluationContext: evaluationContext,
      );
    } catch (ex, stacktrace) {
      if (printErrors) {
        printException(ex, stacktrace);
      }
      return null;
    }
  }

  /// Parses [source] using [parser], throwing a Scriny exception on failure.
  static T _parse<T>({
    required Parser<T> parser,
    required String source,
  }) {
    Result<T> result = parser.parse(source);
    if (result is Success<T>) {
      return result.value;
    }
    throw _diagnose(source, parser, result as Failure);
  }

  /// Recovers the farthest failure after backtracking, only for invalid input.
  static ScrinyParseException _diagnose(String source, Parser parser, Failure failure) {
    List<DiagnosticFrame> frames = [];
    diagnose(parser, output: frames.add).parse(source);
    if (frames.isNotEmpty && frames.first.position >= failure.position) {
      Set<String> messages = frames.map((frame) => frame.failure.message).toSet();
      String message = messages.last;
      if (messages.contains('letter expected') && messages.contains('digit expected') && !messages.contains('"}" expected')) {
        message = 'Expected an expression.';
      }
      failure = Failure(source, frames.first.position, message);
    }
    return ScrinyParseException(source: source, failure: failure);
  }
}

/// A parser for a keyword followed by an identifier boundary.
Parser<String> _keyword(String keyword) => string(keyword).skip(after: word().not()).trim();

/// A parser for identifiers.
final Parser<String> _identifier = (letter() & word().star()).flatten().where(
  (value) => !ScrinyParser.reservedKeywords.contains(value),
  message: 'Identifier cannot be a reserved keyword.',
);

/// A parser for identifier expressions.
final Parser<IdentifierExpression> _identifierLiteral = _identifier.trim().map(
  (value) => IdentifierExpression(
    identifier: value,
  ),
);

/// A parser for expressions.
final Parser<Expression> _expressionParser = () {
  ExpressionBuilder<Expression> builder = ExpressionBuilder<Expression>();

  // An expression :
  Parser<Expression> expression = builder.loopback;

  // Literals :
  Parser<NullLiteral> nullLiteral = _keyword(NullLiteral.keyword).map(
    (_) => const NullLiteral(),
  );
  Parser<NumberLiteral> numberLiteral = (digit().plus() & (char('.') & digit().plus()).optional() & (anyOf('eE') & anyOf('+-').optional() & digit().plus()).optional()).flatten().trim().map(
    NumberLiteral.parse,
  );
  Parser<BooleanLiteral> booleanLiteral = [_keyword(BooleanLiteral.trueKeyword), _keyword(BooleanLiteral.falseKeyword)].toChoiceParser().map(
    BooleanLiteral.parse,
  );
  Parser<StringLiteral> stringLiteral = (char('"') & char('"').neg().star().flatten() & char('"')).trim().map(
    (value) => StringLiteral(
      value: value[1],
    ),
  );
  Parser<ListLiteral> listLiteral = (char('[').trim() & expression.starSeparated(char(',').trim()).map((list) => list.elements) & char(']').trim()).map(
    (values) => ListLiteral(
      value: values[1],
    ),
  );
  Parser<MapLiteral> mapLiteral = (char('{').trim() & (expression.trim() & char(':').trim() & expression).starSeparated(char(',').trim()).map((list) => list.elements) & char('}').trim()).map(
    (values) {
      List<List> pairs = values[1] as List<List>;
      return MapLiteral(
        value: {
          for (List pair in pairs) pair[0] as Expression: pair[2] as Expression,
        },
      );
    },
  );

  // Grouping expressions :
  builder.wrapper(
    char('(').trim(),
    char(')').trim(),
    (_, value, _) => GroupingExpression(
      operand: value,
    ),
  );

  builder
    ..primitive(nullLiteral)
    ..primitive(booleanLiteral)
    ..primitive(_identifierLiteral)
    ..primitive(numberLiteral)
    ..primitive(stringLiteral)
    ..primitive(listLiteral)
    ..primitive(mapLiteral);

  // Accesses :
  Parser<_PostfixOperator> postfixOpParser = [
    (char('[').trim() & expression & char(']').trim()).map(
      (values) => _IndexOperator(
        indexExpression: values[1] as Expression,
      ),
    ),
    (char('(').trim() & expression.starSeparated(char(',').trim()).map((list) => list.elements) & char(')').trim()).map(
      (values) => _CallOperator(
        arguments: values[1] as List<Expression>,
      ),
    ),
  ].toChoiceParser();

  builder.group().postfix(
    postfixOpParser,
    (target, operator) => switch (operator) {
      _CallOperator() => FunctionCallExpression(callee: target, arguments: operator.arguments),
      _IndexOperator() => MemberAccessExpression(object: target, member: operator.indexExpression),
    },
  );

  // Unary expressions :
  builder.group()
    ..prefix(
      char(MinusExpression.minus).trim(),
      (_, operand) => MinusExpression(
        operand: operand,
      ),
    )
    ..prefix(
      char(NotExpression.not).trim(),
      (_, operand) => NotExpression(
        operand: operand,
      ),
    )
    ..prefix(
      _keyword(DeleteExpression.delete),
      (_, operand) => DeleteExpression(
        operand: operand,
      ),
    );

  // Power expressions :
  builder.group().right(
    char(ExponentiationExpression.power).trim(),
    (left, _, right) => ExponentiationExpression(
      left: left,
      right: right,
    ),
  );

  // Multiplicative expressions :
  builder.group()
    ..left(
      char(MultiplicationExpression.times).trim(),
      (left, _, right) => MultiplicationExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      char(DivisionExpression.divide).trim(),
      (left, _, right) => DivisionExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      char(RemainderExpression.modulus).trim(),
      (left, _, right) => RemainderExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      string(IntegerDivisionExpression.quotient).trim(),
      (left, _, right) => IntegerDivisionExpression(
        left: left,
        right: right,
      ),
    );

  // Additive expressions :
  builder.group()
    ..left(
      char(AdditionExpression.plus).trim(),
      (left, _, right) => AdditionExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      char(SubtractionExpression.minus).trim(),
      (left, _, right) => SubtractionExpression(
        left: left,
        right: right,
      ),
    );

  // Relational expressions :
  builder.group()
    ..left(
      string(SuperiorOrEqualExpression.superiorOrEqual).trim(),
      (left, _, right) => SuperiorOrEqualExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      string(InferiorOrEqualExpression.inferiorOrEqual).trim(),
      (left, _, right) => InferiorOrEqualExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      char(SuperiorExpression.superior).trim(),
      (left, _, right) => SuperiorExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      char(InferiorExpression.inferior).trim(),
      (left, _, right) => InferiorExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      _keyword(HasExpression.has),
      (left, _, right) => HasExpression(
        left: left,
        right: right,
      ),
    );

  // Equality expressions :
  builder.group()
    ..left(
      string(EqualityExpression.equal).trim(),
      (left, _, right) => EqualityExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      string(InequalityExpression.different).trim(),
      (left, _, right) => InequalityExpression(
        left: left,
        right: right,
      ),
    );

  // Logical expressions :
  builder.group().left(
    string(AndExpression.and).trim(),
    (left, _, right) => AndExpression(
      left: left,
      right: right,
    ),
  );
  builder.group().left(
    string(OrExpression.or).trim(),
    (left, _, right) => OrExpression(
      left: left,
      right: right,
    ),
  );

  // Conditional expressions :
  builder.group().right(
    (char(ConditionalExpression.conditionSeparator).trim() & expression & char(ConditionalExpression.expressionsSeparator).trim()).map((values) => values[1] as Expression),
    (first, second, third) => ConditionalExpression(
      first: first,
      second: second,
      third: third,
    ),
  );

  // Assignment expressions :
  builder.group().right(
    char(AssignmentExpression.assign).trim(),
    (left, _, right) => AssignmentExpression(
      left: left,
      right: right,
    ),
  );

  // Expression parser is ready to use.
  return builder.build();
}();

/// A parser for statements.
final Parser<List<Statement>> _statementListParser = () {
  // An expression :
  Parser<Expression> expression = _expressionParser;

  // A statement :
  SettableParser<Statement> statement = undefined();

  // Expression statement :
  Parser<ExpressionStatement> expressionStatement = expression.map(
    (expression) => ExpressionStatement(
      expression: expression,
    ),
  );

  // Return statement :
  Parser<ReturnStatement> returnStatement = (_keyword(ReturnStatement.keyword) & expression.optional()).map(
    (value) => ReturnStatement(
      value: value[1],
    ),
  );

  // Continue statement :
  Parser<ContinueStatement> continueStatement = _keyword(ContinueStatement.keyword).map(
    (_) => ContinueStatement(),
  );

  // Break statement :
  Parser<BreakStatement> breakStatement = _keyword(BreakStatement.keyword).map(
    (_) => BreakStatement(),
  );

  // Inline statements :
  Parser<Statement> inlineStatement =
      ([
                returnStatement,
                continueStatement,
                breakStatement,
                expressionStatement,
              ].toChoiceParser() &
              char(';').trim())
          .map(
            (value) => value[0],
          );

  // Blocks :
  Parser<List<Statement>> block = (char('{').trim() & statement.star() & char('}').trim()).map(
    (value) => value[1],
  );
  Parser<IfStatement> ifStatement = (_keyword(IfStatement.ifKeyword) & char('(').trim() & expression & char(')').trim() & block & (_keyword(IfStatement.elseKeyword) & block).optional()).map(
    (value) => IfStatement(
      condition: value[2],
      thenBranch: value[4],
      elseBranch: value[5] == null ? null : value[5][1],
    ),
  );
  Parser<WhileStatement> whileStatement = (_keyword(WhileStatement.keyword) & char('(').trim() & expression & char(')').trim() & block).map(
    (value) => WhileStatement(
      condition: value[2],
      body: value[4],
    ),
  );
  Parser<ForStatement> forStatement = (_keyword(ForStatement.keyword) & char('(').trim() & _identifierLiteral & _keyword(ForStatement.identifierSeparator) & expression & char(')').trim() & block).map(
    (value) => ForStatement(
      identifier: value[2],
      collection: value[4],
      body: value[6],
    ),
  );

  statement.set(
    [
      ifStatement,
      whileStatement,
      forStatement,
      inlineStatement,
    ].toChoiceParser(),
  );

  return statement.star();
}();

/// Represents a postfix operator.
sealed class _PostfixOperator {
  /// Creates a postfix operator instance.
  const _PostfixOperator();
}

/// Represents an index operator.
class _IndexOperator extends _PostfixOperator {
  /// The index expression.
  final Expression indexExpression;

  /// Creates an index operator instance.
  const _IndexOperator({
    required this.indexExpression,
  });
}

/// Represents a call operator.
class _CallOperator extends _PostfixOperator {
  /// The arguments.
  final List<Expression> arguments;

  /// Creates a call operator instance.
  const _CallOperator({
    required this.arguments,
  });
}
