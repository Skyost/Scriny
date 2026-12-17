import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('IfStatement', () {
    test('chains else if branches and renders them inside a block', () {
      String source = '''for (x in [2]) {
  if (x == 1) {
    return 1;
  } else if (x == 2) {
    return 2;
  } else if (missing) {
    return 3;
  } else {
    return 4;
  }
}''';
      Program program = ScrinyParser.parseProgram(source);
      expect(program.toString(), source);
      expect(program.run(), 2);
      expect(ScrinyParser.parseProgram('if (false) {} else if (false) {} else { return 7; }').run(), 7);
      expect(ScrinyParser.parseProgram('if (false) {} else if (false) { return 1; }').run(), isNull);
    });
    test('true branch', () {
      Program program = ScrinyParser.parseProgram('''if (true) {
  return 1;
} else {
  return 2;
}''');
      expect(program.run(), 1);
    });
    test('false branch', () {
      Program program = ScrinyParser.parseProgram('''if (false) {
  return 1;
} else {
  return 2;
}''');
      expect(program.run(), 2);
    });
  });
}
