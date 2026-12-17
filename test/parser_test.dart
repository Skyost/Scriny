import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('ScrinyParser', () {
    test('reports the failing token after backtracking in a block', () {
      try {
        ScrinyParser.parseProgram('if (true) {\r\nb = 2 + ;\r\n}');
        fail('Expected a parse error.');
      } on ScrinyParseException catch (error) {
        expect(error.line, 2);
        expect(error.column, 9);
        expect(error.sourceLine, 'b = 2 + ;');
        expect(error.toString(), 'Line 2, column 9\nb = 2 + ;\n        ^\nExpected an expression.');
      }
    });

    test('reports an error at the end of the last line', () {
      expect(
        () => ScrinyParser.parseExpression('sqrt(\n\t4'),
        throwsA(isA<ScrinyParseException>().having((error) => error.toString(), 'diagnostic', contains('Line 2, column 3\n\t4\n\t ^'))),
      );
    });

    test('parseExpression parses valid expression', () {
      Expression expression = ScrinyParser.parseExpression('1 + 2');
      expect(expression.evaluate(EvaluationContext()), 3);
    });

    test('parseProgram parses and runs valid expression', () {
      Program program = ScrinyParser.parseProgram('1 + 2');
      expect(program.run(), 3);
    });

    test('tryParseProgram returns null on invalid input', () {
      Program? program = ScrinyParser.tryParseProgram('invalid!');
      expect(program, isNull);
    });

    test('parseProgram throws ScrinyParseException on invalid input', () {
      expect(
        () => ScrinyParser.parseProgram('invalid!'),
        throwsA(isA<ScrinyParseException>()),
      );
    });

    test('rejects reserved keywords as identifiers', () {
      for (String keyword in ScrinyParser.reservedKeywords) {
        expect(ScrinyParser.isValidIdentifier(keyword), isFalse);
        expect(
          () => ScrinyParser.parseStatements('for ($keyword in []) {}'),
          throwsA(isA<ScrinyParseException>()),
          reason: 'Should not allow reserved keyword "$keyword" as identifier',
        );
      }
    });

    test('validates the entire identifier', () {
      expect(ScrinyParser.isValidIdentifier('a_12'), isTrue);
      for (String identifier in ['', '1a', 'a-b', 'a b', 'a!', ' a', 'a ']) {
        expect(ScrinyParser.isValidIdentifier(identifier), isFalse, reason: identifier);
        expect(() => EvaluationContext().setIdentifierValue(identifier, 0), throwsArgumentError);
      }
    });

    test('allows identifiers starting with a keyword', () {
      for (String keyword in ScrinyParser.reservedKeywords) {
        for (String suffix in ['Value', '_value', '1']) {
          String identifier = '$keyword$suffix';
          expect(ScrinyParser.isValidIdentifier(identifier), isTrue);
          Program program = ScrinyParser.parseProgram('$identifier = 7; return $identifier + 1;');
          expect(program.run(), 8, reason: identifier);
        }
      }
    });

    test('does not delete a variable when reading a similarly named identifier', () {
      Program program = ScrinyParser.parseProgram('x = 3; deletex = 9; return [deletex, x];');
      expect(program.run(), [9, 3]);
    });

    test('allows punctuation immediately after a keyword', () {
      Program program = ScrinyParser.parseProgram('if(true){return(42);}else{return 0;}');
      expect(program.run(), 42);
    });
  });
}
