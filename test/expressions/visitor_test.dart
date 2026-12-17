import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('ExpressionVisitor', () {
    test('distinguishes function names from variable reads', () {
      Expression expression = Expression.parse('sqrt(a^2 + b^2) + abs(a)');
      expect(expression.identifiers, {'a', 'b'});
      expect(expression.functions, {'sqrt', 'abs'});
      expect(expression.missingIdentifiers(EvaluationContext(constants: {'a': null})), {'b'});
    });

    test('inspects both branches and nested targets without executing them', () {
      Expression expression = Expression.parse('out = flag ? (items[i] = f(-x)) : delete data[k]');
      ExpressionAnalysis analysis = expression.analyze();
      expect(analysis.identifiers, {'flag', 'items', 'i', 'x', 'data', 'k'});
      expect(analysis.functions, {'f'});
      expect(analysis.hasAssignments, isTrue);
      expect(analysis.hasDeletes, isTrue);
      expect(analysis.hasFunctionCalls, isTrue);
    });

    test('visits indirect calls, map keys and list elements', () {
      Expression expression = Expression.parse('table[i]({key: [a, b, a]})');
      ExpressionAnalysis analysis = expression.analyze();
      expect(analysis.functions, isEmpty);
      expect(analysis.hasFunctionCalls, isTrue);
      expect(analysis.hasAssignments, isFalse);
      expect(analysis.hasDeletes, isFalse);
      _IdentifierVisitor visitor = _IdentifierVisitor();
      expression.accept(visitor);
      expect(visitor.names, ['table', 'i', 'key', 'a', 'b', 'a']);
    });
  });
}

class _IdentifierVisitor extends ExpressionVisitor {
  final List<String> names = [];

  @override
  void visitIdentifier(IdentifierExpression expression) => names.add(expression.identifier);
}
