import 'package:scriny/src/expressions/expressions.dart';

/// Visits expressions in source order without evaluating them.
/// Override a visit method and call its superclass implementation to visit children.
class ExpressionVisitor {
  /// Creates a new expression visitor.
  const ExpressionVisitor();

  /// Dispatches [expression] to the corresponding visit method.
  void visit(Expression expression) {
    switch (expression) {
      case IdentifierExpression():
        visitIdentifier(expression);
      case FunctionCallExpression():
        visitFunctionCall(expression);
      case MemberAccessExpression():
        visitMemberAccess(expression);
      case GroupingExpression():
        visitGrouping(expression);
      case AssignmentExpression():
        visitAssignment(expression);
      case DeleteExpression():
        visitDelete(expression);
      case BinaryExpression():
        visitBinary(expression);
      case UnaryExpression():
        visitUnary(expression);
      case TernaryExpression():
        visitTernary(expression);
      case InterpolatedStringExpression():
        visitInterpolatedString(expression);
      case Literal():
        visitLiteral(expression);
    }
  }

  /// Visits an identifier.
  void visitIdentifier(IdentifierExpression expression) {}

  /// Visits the callee and arguments of a function call.
  void visitFunctionCall(FunctionCallExpression expression) {
    visit(expression.callee);
    expression.arguments.forEach(visit);
  }

  /// Visits an indexed expression and its index.
  void visitMemberAccess(MemberAccessExpression expression) {
    visit(expression.object);
    visit(expression.member);
  }

  /// Visits a parenthesized expression.
  void visitGrouping(GroupingExpression expression) => visit(expression.operand);

  /// Visits an assignment.
  void visitAssignment(AssignmentExpression expression) => visitBinary(expression);

  /// Visits a deletion.
  void visitDelete(DeleteExpression expression) => visitUnary(expression);

  /// Visits both operands of a binary expression.
  void visitBinary(BinaryExpression expression) {
    visit(expression.left);
    visit(expression.right);
  }

  /// Visits the operand of a unary expression.
  void visitUnary(UnaryExpression expression) => visit(expression.operand);

  /// Visits all operands, including both branches of a conditional.
  void visitTernary(TernaryExpression expression) {
    visit(expression.first);
    visit(expression.second);
    visit(expression.third);
  }

  /// Visits the expressions embedded in a string.
  void visitInterpolatedString(InterpolatedStringExpression expression) => expression.parts.whereType<Expression>().forEach(visit);

  /// Visits the expressions in a list or map literal.
  void visitLiteral(Literal literal) {
    if (literal is ListLiteral) {
      literal.value.whereType<Expression>().forEach(visit);
    } else if (literal is MapLiteral) {
      for (MapEntry entry in literal.value.entries) {
        if (entry.key is Expression) {
          visit(entry.key);
        }
        if (entry.value is Expression) {
          visit(entry.value);
        }
      }
    }
  }
}

/// Static information about an expression, including branches that may never run.
class ExpressionAnalysis {
  /// Names read as values, excluding direct function names and write-only targets.
  final Set<String> identifiers;

  /// Names of directly called functions.
  final Set<String> functions;

  /// Whether this expression contains a call, including an indirect one.
  final bool hasFunctionCalls;

  /// Whether this expression contains an assignment.
  final bool hasAssignments;

  /// Whether this expression contains a deletion.
  final bool hasDeletes;

  /// Analyzes [expression] in a single traversal.
  factory ExpressionAnalysis(Expression expression) {
    _AnalysisVisitor visitor = _AnalysisVisitor();
    visitor.visit(expression);
    return ExpressionAnalysis._(visitor);
  }

  ExpressionAnalysis._(_AnalysisVisitor visitor)
    : identifiers = Set.unmodifiable(visitor.identifiers),
      functions = Set.unmodifiable(visitor.functions),
      hasFunctionCalls = visitor.hasFunctionCalls,
      hasAssignments = visitor.hasAssignments,
      hasDeletes = visitor.hasDeletes;

  /// Returns the referenced variables that are absent from [context].
  Set<String> missingIdentifiers(EvaluationContext context) => identifiers.where((name) => !context.hasIdentifierValue(name)).toSet();
}

class _AnalysisVisitor extends ExpressionVisitor {
  final Set<String> identifiers = {};
  final Set<String> functions = {};
  bool hasFunctionCalls = false;
  bool hasAssignments = false;
  bool hasDeletes = false;

  @override
  void visitIdentifier(IdentifierExpression expression) => identifiers.add(expression.identifier);

  @override
  void visitFunctionCall(FunctionCallExpression expression) {
    hasFunctionCalls = true;
    Expression callee = expression.callee;
    if (callee is IdentifierExpression) {
      functions.add(callee.identifier);
      expression.arguments.forEach(visit);
    } else {
      super.visitFunctionCall(expression);
    }
  }

  @override
  void visitAssignment(AssignmentExpression expression) {
    hasAssignments = true;
    if (expression.symbol == AssignmentExpression.assign && expression.left is IdentifierExpression) {
      visit(expression.right);
    } else {
      super.visitAssignment(expression);
    }
  }

  @override
  void visitDelete(DeleteExpression expression) {
    hasDeletes = true;
    super.visitDelete(expression);
  }
}

/// Allows to inspect an expression without running it.
extension ExpressionInspection on Expression {
  /// Visits the expression and its children.
  void accept(ExpressionVisitor visitor) => visitor.visit(this);

  /// Collects the names and operations used by this expression.
  ExpressionAnalysis analyze() => ExpressionAnalysis(this);

  /// Returns the variable names read by this expression.
  Set<String> get identifiers => analyze().identifiers;

  /// Returns the names of directly called functions.
  Set<String> get functions => analyze().functions;

  /// Returns the variable names missing from [context].
  Set<String> missingIdentifiers(EvaluationContext context) => analyze().missingIdentifiers(context);
}
