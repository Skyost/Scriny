import 'package:scriny/scriny.dart';
import 'package:test/test.dart';

void main() {
  group('AssignmentExpression', () {
    test('assigns and returns variable', () {
      Program program = ScrinyParser.parseProgram('x = 5; return x;');
      expect(program.run(), 5);
    });
    test('evaluates a destructive right-hand side only once', () {
      Program program = ScrinyParser.parseProgram('list = [1, 2, 3]; first = delete list[0]; return [first, list];');
      expect(program.run(), [
        1,
        [2, 3],
      ]);
    });
    test('evaluates nested assignments only once', () {
      Program program = ScrinyParser.parseProgram('x = 0; a = b = (x = x + 1); return [x, a, b];');
      expect(program.run(), [1, 1, 1]);
    });
    test('assigns to list index', () {
      Program program = ScrinyParser.parseProgram('''
l = [1, 2, 3];
l[1] = 42;
return l[1];
''');
      expect(program.run(), 42);
    });

    test('assigns to map key', () {
      Program program = ScrinyParser.parseProgram('''
m = {"a": 1};
m["b"] = 99;
return m["b"];
''');
      expect(program.run(), 99);
    });

    test('throws on invalid collection', () {
      Program program = ScrinyParser.parseProgram('''
x = 5;
x[0] = 1;
''');
      expect(() => program.run(), throwsArgumentError);
    });
  });
}
