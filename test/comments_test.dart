import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('Comments', () {
    test('skips comments between tokens without changing division', () {
      expect(ScrinyParser.parseProgram('/* test */ 8/* / */ / 2 // end').run(), 4);
      expect(ScrinyParser.parseProgram('8/* test *//2').run(), 4);
      expect(ScrinyParser.parseProgram('8 / /* test */ 2').run(), 4);
      expect(ScrinyParser.parseProgram('x = 8; x /= /* test */ 2; return x;').run(), 4);
      expect(ScrinyParser.parseProgram('1 // skip\r\n+ 2 // skip\r+ 3').run(), 6);
      expect(ScrinyParser.parseProgram('if/*a*/(true) { //b\nreturn/*\nc*/sqrt/*d*/(9); }').run(), 3);
    });

    test('allows empty programs and leaves strings and identifiers alone', () {
      expect(ScrinyParser.parseStatements(' \t// ignored\n/* ignored */'), isEmpty);
      expect(ScrinyParser.parseProgram('"https://a/*b*/"').run(), 'https://a/*b*/');
      expect(ScrinyParser.isValidIdentifier('a/*b*/'), isFalse);
      expect(ScrinyParser.tryParseProgram('1/*b*/2'), isNull);
      expect(ScrinyParser.tryParseProgram('1 /* unfinished'), isNull);
      expect(ScrinyParser.tryParseProgram('/* unfinished'), isNull);
    });

    test('preserves line and column numbers and respects parser options', () {
      expect(
        () => ScrinyParser.parseProgram('/* skip\nthis */\nreturn 1 + ;'),
        throwsA(isA<ScrinyParseException>().having((error) => error.line, 'line', 3).having((error) => error.column, 'column', 12)),
      );
      expect(() => Expression.parse('a /* skip */ += 2', options: const ParserOptions.readOnly()), throwsA(isA<ScrinyParseException>()));
      expect(Expression.parse('1 // a = 2', options: const ParserOptions.readOnly()).evaluate(EvaluationContext()), 1);
    });
  });
}
