import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('Expression and statement equality', () {
    void checkEquality(Object first, Object second) {
      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect({first}.contains(second), isTrue);
      expect({first: 42}[second], 42);
    }

    for (String source in ['[1, 2]', '{"a": 1}', 'sqrt(4)', 'max([1, 2][0], abs(-1))']) {
      test('compares separate parses of $source', () {
        checkEquality(ScrinyParser.parseExpression(source), ScrinyParser.parseExpression(source));
      });
    }

    test('ignores the order of map entries', () {
      checkEquality(
        ScrinyParser.parseExpression('{"a": [1], "b": sqrt(4)}'),
        ScrinyParser.parseExpression('{"b": sqrt(4), "a": [1]}'),
      );
    });

    test('distinguishes a list expression from a literal holding the same list', () {
      List<Expression> values = [const NumberLiteral(value: 1)];
      ListLiteral expression = ListLiteral(value: values);
      Literal<List<Expression>> literal = Literal(value: values);
      expect(expression, isNot(literal));
      expect(literal, isNot(expression));
    });

    test('preserves value equality for scalar literals', () {
      checkEquality(const NumberLiteral(value: 1), const Literal<num>(value: 1));
    });

    for (String source in ['if (true) { return 1; }', 'if (true) {} else { return 2; }', 'while (true) { break; }', 'for (i in range(2)) { print(i); }']) {
      test('compares separate parses of $source', () {
        checkEquality(ScrinyParser.parseStatements(source).single, ScrinyParser.parseStatements(source).single);
      });
    }
  });
}
