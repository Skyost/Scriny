import 'package:petitparser/debug.dart';
import 'package:petitparser/petitparser.dart';
import 'package:scriny/src/exceptions/exceptions.dart';
import 'package:scriny/src/expressions/expressions.dart';
import 'package:scriny/src/program.dart';
import 'package:scriny/src/statements/statements.dart';
import 'package:scriny/src/utils/utils.dart';

/// Selects which operations may appear in parsed code.
class ParserOptions {
  /// Whether variables and collection elements can be assigned.
  final bool allowAssignments;

  /// Whether the delete operator can be used.
  final bool allowDelete;

  /// Whether programs may contain statements.
  final bool allowStatements;

  /// Directly callable names. Null allows all calls, including indirect calls.
  final Set<String>? allowedFunctions;

  /// Allows all syntax by default.
  const ParserOptions({
    this.allowAssignments = true,
    this.allowDelete = true,
    this.allowStatements = true,
    this.allowedFunctions,
  });

  /// Accepts only expressions without writes or deletions.
  /// Only explicitly trusted functions should be enabled.
  const ParserOptions.readOnly({Set<String> allowedFunctions = const {}})
    : this(
        allowAssignments: false,
        allowDelete: false,
        allowStatements: false,
        allowedFunctions: allowedFunctions,
      );

  static final Expando<_Grammar> _grammars = Expando();

  _Grammar get _grammar => _grammars[this] ??= _Grammar(this);
}

class _Grammar {
  final ParserOptions options;
  late final Parser<Expression> expression = _buildExpressionParser(options);
  late final Parser<Expression> completeExpression = expression.trim(_spacing).end();
  late final Parser<List<Statement>> statements = _buildStatementListParser(expression).trim(_spacing).end();

  _Grammar(this.options);
}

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
  static Expression parseExpression(String expression, {ParserOptions options = const ParserOptions()}) => _parse(
    parser: options._grammar.completeExpression,
    source: expression,
  );

  /// Parses a list of statements from a string.
  static List<Statement> parseStatements(String statements, {ParserOptions options = const ParserOptions()}) {
    if (!options.allowStatements) {
      throw ScrinyParseException(source: statements, failure: Failure(statements, 0, 'Statements are disabled.'));
    }
    return _parse(parser: options._grammar.statements, source: statements);
  }

  /// Parses an expression or a list of statements without executing it.
  static Program parseProgram(
    String expressionOrStatement, {
    EvaluationContext? evaluationContext,
    ParserOptions options = const ParserOptions(),
  }) {
    if (!options.allowStatements) {
      return Program(
        statements: [ReturnStatement(value: parseExpression(expressionOrStatement, options: options))],
        evaluationContext: evaluationContext,
      );
    }
    Result<Expression> parseExpressionResult = options._grammar.completeExpression.parse(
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
    Result<List<Statement>> parseStatementsResult = options._grammar.statements.parse(expressionOrStatement);
    if (parseStatementsResult is Success) {
      List<Statement> statements = parseStatementsResult.value;
      return Program(
        statements: statements,
        evaluationContext: evaluationContext,
      );
    }
    throw _diagnose(expressionOrStatement, options._grammar.statements, parseStatementsResult as Failure);
  }

  /// Parses an expression or a list of statements, returning null on failure.
  static Program? tryParseProgram(
    String expressionOrStatement, {
    EvaluationContext? evaluationContext,
    ParserOptions options = const ParserOptions(),
    bool printErrors = false,
  }) {
    try {
      return parseProgram(
        expressionOrStatement,
        options: options,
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

/// Whitespace and comments can appear between any two tokens.
final Parser<void> _spacing = [
  whitespace(),
  string('//') & noneOf('\r\n').star(),
  string('/*') & any(message: 'Unterminated block comment.').starLazy(string('*/')) & string('*/'),
].toChoiceParser();

/// Consume spacing once per matched token, instead of before every alternative.
/// The outer parsers handle any leading spacing.
extension _TokenParser<T> on Parser<T> {
  Parser<T> _lexeme() => trim(failure(), _spacing);
}

/// A parser for a keyword followed by an identifier boundary.
Parser<String> _keyword(String keyword) => string(keyword).skip(after: word().not())._lexeme();

/// A parser for identifiers.
final Parser<String> _identifier = (letter() & word().star()).flatten().where(
  (value) => !ScrinyParser.reservedKeywords.contains(value),
  message: 'Identifier cannot be a reserved keyword.',
);

/// A parser for identifier expressions.
final Parser<IdentifierExpression> _identifierLiteral = _identifier._lexeme().map(
  (value) => IdentifierExpression(
    identifier: value,
  ),
);

/// Reports a disabled operator where it appears, even inside a skipped branch.
Parser<String> _guard(Parser<String> parser, bool allowed, String message) {
  if (allowed) {
    return parser;
  }
  return parser.token().map(
    (token) => throw ScrinyParseException(
      source: token.buffer,
      failure: Failure(token.buffer, token.start, message),
    ),
  );
}

/// A parser for literal text, escape sequences and embedded expressions.
Parser<Expression> _buildStringParser(Parser<Expression> expression) {
  Parser<String> escaped = (char(r'\') & any()).map((values) {
    String character = values[1];
    return StringLiteral.escapes[character] ?? '\\$character';
  });
  Parser<String> text = [
    noneOf(r'"\$').plus().flatten(),
    escaped,
    char(r'$').skip(after: char('{').not()),
  ].toChoiceParser().plus().map((parts) => parts.join());
  Parser<Expression> interpolation = expression.skip(before: string(r'${')._lexeme(), after: char('}'));
  Parser<Object> part = <Parser<Object>>[text, interpolation].toChoiceParser();
  return part.star().skip(before: char('"'), after: char('"'))._lexeme().map((parts) {
    if (parts.isEmpty) {
      return const StringLiteral(value: '');
    }
    if (parts case [String text]) {
      return StringLiteral(value: text);
    }
    return InterpolatedStringExpression(parts: parts);
  });
}

/// A parser for expressions.
Parser<Expression> _buildExpressionParser(ParserOptions options) {
  ExpressionBuilder<Expression> builder = ExpressionBuilder<Expression>();

  // An expression :
  Parser<Expression> expression = builder.loopback;

  // Literals :
  Parser<NullLiteral> nullLiteral = _keyword(NullLiteral.keyword).map(
    (_) => const NullLiteral(),
  );
  Parser<NumberLiteral> numberLiteral = (digit().plus() & (char('.') & digit().plus()).optional() & (anyOf('eE') & anyOf('+-').optional() & digit().plus()).optional()).flatten()._lexeme().map(
    NumberLiteral.parse,
  );
  Parser<BooleanLiteral> booleanLiteral = [_keyword(BooleanLiteral.trueKeyword), _keyword(BooleanLiteral.falseKeyword)].toChoiceParser().map(
    BooleanLiteral.parse,
  );
  Parser<Expression> stringLiteral = _buildStringParser(expression);
  Parser<ListLiteral> listLiteral = (char('[')._lexeme() & expression.starSeparated(char(',')._lexeme()).map((list) => list.elements) & char(']')._lexeme()).map(
    (values) => ListLiteral(
      value: values[1],
    ),
  );
  Parser<MapLiteral> mapLiteral = (char('{')._lexeme() & (expression & char(':')._lexeme() & expression).starSeparated(char(',')._lexeme()).map((list) => list.elements) & char('}')._lexeme()).map(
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
    char('(')._lexeme(),
    char(')')._lexeme(),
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
  Set<String>? allowedFunctions = options.allowedFunctions;
  Parser callStart = allowedFunctions == null ? char('(')._lexeme() : char('(').token()._lexeme();
  Parser<_PostfixOperator> postfixOpParser = [
    (char('[')._lexeme() & expression & char(']')._lexeme()).map(
      (values) => _IndexOperator(
        indexExpression: values[1] as Expression,
      ),
    ),
    (callStart & expression.starSeparated(char(',')._lexeme()).map((list) => list.elements) & char(')')._lexeme()).map(
      (values) => _CallOperator(
        start: allowedFunctions == null ? null : values[0],
        arguments: values[1] as List<Expression>,
      ),
    ),
  ].toChoiceParser();

  builder.group().postfix(
    postfixOpParser,
    (target, operator) => switch (operator) {
      _CallOperator() => operator.call(target, allowedFunctions),
      _IndexOperator() => MemberAccessExpression(object: target, member: operator.indexExpression),
    },
  );

  // Unary expressions :
  builder.group()
    ..prefix(
      char(MinusExpression.minus)._lexeme(),
      (_, operand) => MinusExpression(
        operand: operand,
      ),
    )
    ..prefix(
      char(NotExpression.not)._lexeme(),
      (_, operand) => NotExpression(
        operand: operand,
      ),
    )
    ..prefix(
      _guard(_keyword(DeleteExpression.delete), options.allowDelete, 'Deletion is disabled.'),
      (_, operand) => DeleteExpression(
        operand: operand,
      ),
    );

  // Power expressions :
  builder.group().right(
    char(ExponentiationExpression.power)._lexeme(),
    (left, _, right) => ExponentiationExpression(
      left: left,
      right: right,
    ),
  );

  // Multiplicative expressions :
  builder.group()
    ..left(
      char(MultiplicationExpression.times)._lexeme(),
      (left, _, right) => MultiplicationExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      char(DivisionExpression.divide)._lexeme(),
      (left, _, right) => DivisionExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      char(RemainderExpression.modulus)._lexeme(),
      (left, _, right) => RemainderExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      string(IntegerDivisionExpression.quotient)._lexeme(),
      (left, _, right) => IntegerDivisionExpression(
        left: left,
        right: right,
      ),
    );

  // Additive expressions :
  builder.group()
    ..left(
      char(AdditionExpression.plus)._lexeme(),
      (left, _, right) => AdditionExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      char(SubtractionExpression.minus)._lexeme(),
      (left, _, right) => SubtractionExpression(
        left: left,
        right: right,
      ),
    );

  // Relational expressions :
  builder.group()
    ..left(
      string(SuperiorOrEqualExpression.superiorOrEqual)._lexeme(),
      (left, _, right) => SuperiorOrEqualExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      string(InferiorOrEqualExpression.inferiorOrEqual)._lexeme(),
      (left, _, right) => InferiorOrEqualExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      char(SuperiorExpression.superior)._lexeme(),
      (left, _, right) => SuperiorExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      char(InferiorExpression.inferior)._lexeme(),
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
      string(EqualityExpression.equal)._lexeme(),
      (left, _, right) => EqualityExpression(
        left: left,
        right: right,
      ),
    )
    ..left(
      string(InequalityExpression.different)._lexeme(),
      (left, _, right) => InequalityExpression(
        left: left,
        right: right,
      ),
    );

  // Logical expressions :
  builder.group().left(
    string(AndExpression.and)._lexeme(),
    (left, _, right) => AndExpression(
      left: left,
      right: right,
    ),
  );
  builder.group().left(
    string(OrExpression.or)._lexeme(),
    (left, _, right) => OrExpression(
      left: left,
      right: right,
    ),
  );

  // Null-coalescing expressions :
  builder.group().right(
    string(CoalescingExpression.coalesce)._lexeme(),
    (left, _, right) => CoalescingExpression(
      left: left,
      right: right,
    ),
  );

  // Conditional expressions :
  builder.group().right(
    (char(ConditionalExpression.conditionSeparator)._lexeme() & expression & char(ConditionalExpression.expressionsSeparator)._lexeme()).map((values) => values[1] as Expression),
    (first, second, third) => ConditionalExpression(
      first: first,
      second: second,
      third: third,
    ),
  );

  // Assignment expressions :
  builder.group().right(
    _guard(AssignmentExpression.operators.map(string).toChoiceParser()._lexeme(), options.allowAssignments, 'Assignments are disabled.'),
    (left, symbol, right) => AssignmentExpression(
      symbol: symbol,
      left: left,
      right: right,
    ),
  );

  // Expression parser is ready to use.
  return builder.build();
}

/// A parser for statements.
Parser<List<Statement>> _buildStatementListParser(Parser<Expression> expression) {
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
              char(';')._lexeme())
          .map(
            (value) => value[0],
          );

  // Blocks :
  Parser<List<Statement>> block = (char('{')._lexeme() & statement.star() & char('}')._lexeme()).map(
    (value) => value[1],
  );
  SettableParser<IfStatement> ifStatement = undefined();
  Parser<List<Statement>> elseBranch = [
    block,
    ifStatement.map<List<Statement>>((value) => [value]),
  ].toChoiceParser();
  ifStatement.set(
    (_keyword(IfStatement.ifKeyword) & char('(')._lexeme() & expression & char(')')._lexeme() & block & (_keyword(IfStatement.elseKeyword) & elseBranch).optional()).map(
      (value) => IfStatement(
        condition: value[2],
        thenBranch: value[4],
        elseBranch: value[5] == null ? null : value[5][1],
      ),
    ),
  );
  Parser<WhileStatement> whileStatement = (_keyword(WhileStatement.keyword) & char('(')._lexeme() & expression & char(')')._lexeme() & block).map(
    (value) => WhileStatement(
      condition: value[2],
      body: value[4],
    ),
  );
  Parser<ForStatement> forStatement = (_keyword(ForStatement.keyword) & char('(')._lexeme() & _identifierLiteral & _keyword(ForStatement.identifierSeparator) & expression & char(')')._lexeme() & block).map(
    (value) => ForStatement(
      identifier: value[2],
      collection: value[4],
      body: value[6],
    ),
  );

  statement.set(
    <Parser<Statement>>[
      ifStatement,
      whileStatement,
      forStatement,
      inlineStatement,
    ].toChoiceParser(),
  );

  return statement.star();
}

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
  /// The opening parenthesis when checking restricted calls.
  final Token<String>? start;

  /// The arguments.
  final List<Expression> arguments;

  /// Creates a call operator instance.
  const _CallOperator({
    required this.arguments,
    required this.start,
  });

  FunctionCallExpression call(Expression target, Set<String>? allowedFunctions) {
    if (allowedFunctions != null && (target is! IdentifierExpression || !allowedFunctions.contains(target.identifier))) {
      throw ScrinyParseException(
        source: start!.buffer,
        failure: Failure(start!.buffer, start!.start, 'This function call is not allowed.'),
      );
    }
    return FunctionCallExpression(callee: target, arguments: arguments, requireMatchingIdentifier: allowedFunctions != null);
  }
}
