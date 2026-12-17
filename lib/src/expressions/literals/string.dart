import 'package:scriny/src/expressions/literals/literal.dart';

/// An expression that represents a string.
class StringLiteral extends Literal<String> {
  /// The supported escape sequences, indexed by the character after the backslash.
  static const Map<String, String> escapes = {
    '"': '"',
    r'\': r'\',
    r'$': r'$',
    'n': '\n',
    'r': '\r',
    't': '\t',
    'b': '\b',
    'f': '\f',
  };

  /// Creates a new string literal instance.
  const StringLiteral({
    required super.value,
  });
}
