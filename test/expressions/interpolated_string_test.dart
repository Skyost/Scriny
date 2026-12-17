import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('InterpolatedStringExpression', () {
    test('decodes escapes and preserves literal dollars and unknown escapes', () {
      Expression expression = Expression.parse(r'"\"\\\n\r\t\b\f\${name} $5 \q"');
      expect(expression, isA<StringLiteral>());
      expect(
        expression.evaluate(EvaluationContext()),
        '"\\\n\r\t\b\f'
        r'${name} $5 \q',
      );
      expect(Expression.parse(expression.toString()), expression);
      expect(Expression.parse(r'"$name"'), const StringLiteral(value: r'$name'));
    });

    test('evaluates embedded expressions once from left to right', () {
      Program program = ScrinyParser.parseProgram(r'name = "Jean"; i = 0; return "Bonjour ${name} ! ${i += 1}${i += 1} ${null}";');
      expect(program.run(), 'Bonjour Jean ! 12 null');
      expect(program.evaluationContext.getIdentifierValue('i'), 2);
    });

    test('preserves whitespace and renders nested strings, maps and escaped markers', () {
      String source = r'"// \${a} ${ /*start*/ {"x": "v${2}"}["x"] } /* end */ ${1 + 1}  "';
      Expression expression = Expression.parse(source);
      expect(expression.evaluate(EvaluationContext()), r'// ${a} v2 /* end */ 2  ');
      Expression reparsed = Expression.parse(expression.toString());
      expect(reparsed, expression);
      expect(reparsed.hashCode, expression.hashCode);
    });

    test('inspects substitutions without evaluating them', () {
      ExpressionAnalysis analysis = Expression.parse(r'"${name} ${sqrt(x)} ${y += 1} ${delete z}"').analyze();
      expect(analysis.identifiers, {'name', 'x', 'y', 'z'});
      expect(analysis.functions, {'sqrt'});
      expect(analysis.hasAssignments, isTrue);
      expect(analysis.hasDeletes, isTrue);
    });

    test('uses the same parser restrictions and limits inside substitutions', () {
      for (String source in [r'"${print(1)}"', r'"${x = 1}"', r'"${delete a}"']) {
        expect(() => Expression.parse(source, options: const ParserOptions.readOnly()), throwsA(isA<ScrinyParseException>()));
      }
      Program program = ScrinyParser.parseProgram(r'"${range(10)}"');
      expect(() => program.run(limits: const ExecutionLimits(maxCollectionLength: 2)), throwsA(isA<ExecutionLimitException>()));
    });

    test('rejects empty or incomplete substitutions', () {
      for (String source in [r'"${}"', r'"${1 + }"', r'"${x"', r'"abc\"']) {
        expect(() => Expression.parse(source), throwsA(isA<ScrinyParseException>()), reason: source);
      }
    });
  });
}
