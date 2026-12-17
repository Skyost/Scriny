import 'package:petitparser/petitparser.dart';

/// An exception thrown when Scriny cannot parse some source code.
class ScrinyParseException implements Exception {
  /// The source code that failed to parse.
  final String source;

  /// The parser failure.
  final Failure failure;

  /// Creates a new Scriny parse exception.
  const ScrinyParseException({
    required this.source,
    required this.failure,
  });

  /// The one-based line number.
  int get line => failure.location.line;

  /// The one-based column number.
  int get column => failure.location.column;

  /// The line containing the error, without its line terminator.
  String get sourceLine {
    int start = failure.position - column + 1;
    int end = source.indexOf(RegExp(r'[\r\n]'), start);
    return source.substring(start, end == -1 ? source.length : end);
  }

  @override
  String toString() {
    String text = sourceLine;
    String padding = text.substring(0, column - 1).replaceAll(RegExp(r'[^\t]'), ' ');
    return 'Line $line, column $column\n$text\n$padding^\n${failure.message}';
  }
}
