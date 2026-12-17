import 'dart:math' as math;

import 'package:scriny/src/execution_limits.dart';
import 'package:scriny/src/functions/function.dart';
import 'package:scriny/src/utils/type_acceptor.dart';

/// Optional functions to add to an evaluation context alongside its defaults.
abstract final class FunctionGroups {
  /// Additional arithmetic functions.
  static final List<EvaluableFunction> mathematics = List.unmodifiable([
    EvaluableFunction.binary('gcd', (int a, int b) => a.gcd(b)),
    EvaluableFunction.binary('lcm', (int a, int b) => a == 0 || b == 0 ? 0 : (a ~/ a.gcd(b) * b).abs()),
    EvaluableFunction.unary('factorial', _factorial),
    EvaluableFunction.unary('log10', (num value) => math.log(value) / math.ln10),
    EvaluableFunction.unary('log2', (num value) => math.log(value) / math.ln2),
    EvaluableFunction.callback(
      'clamp',
      (arguments) => (arguments.first as num).clamp(arguments[1] as num, arguments[2] as num),
      minimumArguments: 3,
      maximumArguments: 3,
      argumentsTypes: const [NumberTypeAcceptor(), NumberTypeAcceptor(), NumberTypeAcceptor()],
    ),
  ]);

  /// Aggregates over lists of numbers.
  static final List<EvaluableFunction> statistics = List.unmodifiable([
    _aggregate('sum', _sum),
    _aggregate('mean', (values) => _sum(values) / values.length),
    _aggregate('median', _median),
  ]);

  /// Operations that return copies without modifying their inputs.
  static final List<EvaluableFunction> collections = List.unmodifiable([
    EvaluableFunction.unary('sort', _sort),
    EvaluableFunction.unary('reverse', (List values) => values.reversed.toList()),
    EvaluableFunction.unary('keys', (Map map) => map.keys.toList()),
    EvaluableFunction.unary('values', (Map map) => map.values.toList()),
    EvaluableFunction.callback(
      'slice',
      _slice,
      minimumArguments: 2,
      maximumArguments: 3,
      argumentsTypes: const [
        MultipleTypesAcceptor(types: [ListTypeAcceptor(), StringTypeAcceptor()]),
        IntTypeAcceptor(),
        IntTypeAcceptor(),
      ],
    ),
  ]);

  /// String manipulation functions.
  static final List<EvaluableFunction> strings = List.unmodifiable([
    EvaluableFunction.binary('join', (List values, String separator) => values.join(separator)),
    EvaluableFunction.binary('split', _split),
    EvaluableFunction.callback(
      'replace',
      (arguments) => (arguments.first as String).replaceAll(arguments[1] as String, arguments[2] as String),
      minimumArguments: 3,
      maximumArguments: 3,
      argumentsTypes: const [StringTypeAcceptor(), StringTypeAcceptor(), StringTypeAcceptor()],
    ),
    EvaluableFunction.unary('upper', (String value) => value.toUpperCase()),
    EvaluableFunction.unary('lower', (String value) => value.toLowerCase()),
    EvaluableFunction.unary('trim', (String value) => value.trim()),
  ]);

  /// Conversions between primitive values.
  static final List<EvaluableFunction> conversions = List.unmodifiable([
    EvaluableFunction.unary('int', (Object? value) => value is num ? value.toInt() : int.parse(value.toString())),
    EvaluableFunction.unary('double', (Object? value) => value is num ? value.toDouble() : double.parse(value.toString())),
    EvaluableFunction.unary('string', (Object? value) => value.toString()),
    EvaluableFunction.unary('bool', _bool),
  ]);

  /// Random functions sharing a single, optionally seeded generator.
  static List<EvaluableFunction> random([math.Random? generator]) {
    math.Random random = generator ?? math.Random();
    return [
      EvaluableFunction.callback('random', (_) => random.nextDouble(), maximumArguments: 0),
      EvaluableFunction.callback(
        'randint',
        (arguments) => _randomInteger(random, arguments),
        minimumArguments: 2,
        maximumArguments: 3,
        argumentsTypes: const [IntTypeAcceptor(), IntTypeAcceptor(), ListTypeAcceptor<int>()],
      ),
      EvaluableFunction.unary('choice', (List values) {
        if (values.isEmpty) {
          throw ArgumentError('Cannot choose from an empty list.');
        }
        return values[random.nextInt(values.length)];
      }),
      EvaluableFunction.unary('shuffle', (List values) => List.of(values)..shuffle(random)),
    ];
  }

  /// All optional functions, excluding the default functions.
  static List<EvaluableFunction> all({math.Random? generator}) => [
    ...mathematics,
    ...statistics,
    ...collections,
    ...strings,
    ...conversions,
    ...random(generator),
  ];

  static num _factorial(int n) {
    if (n < 0 || n > 170) {
      throw RangeError.range(n, 0, 170);
    }
    // Switch to floating point before overflowing a signed 64-bit integer.
    num result = n > 20 ? 1.0 : 1;
    for (int i = 2; i <= n; i++) {
      result *= i;
    }
    return result;
  }

  static EvaluableFunction _aggregate(String name, num Function(List<num>) aggregate) => EvaluableFunction.callback(
    name,
    (arguments) {
      List<num> values = (arguments.first as List).cast<num>();
      if (values.isEmpty && name != 'sum') {
        throw ArgumentError('$name expects a nonempty list.');
      }
      return aggregate(values);
    },
    minimumArguments: 1,
    maximumArguments: 1,
    argumentsTypes: const [ListTypeAcceptor<num>()],
  );

  static num _sum(List<num> values) => values.fold<num>(0, (sum, value) => sum + value);

  static num _median(List<num> values) {
    List<num> sorted = List.of(values)..sort();
    int middle = sorted.length ~/ 2;
    return sorted.length.isOdd ? sorted[middle] : sorted[middle - 1] / 2 + sorted[middle] / 2;
  }

  static List _sort(List values) {
    if (values.every((value) => value is num)) {
      return List<num>.of(values.cast<num>())..sort();
    }
    if (values.every((value) => value is String)) {
      return List<String>.of(values.cast<String>())..sort();
    }
    throw ArgumentError('Expected a list of numbers or a list of strings.');
  }

  static Object _slice(List<Object?> arguments) {
    Object? value = arguments.first;
    int start = arguments[1] as int;
    int? end = arguments.length == 3 ? arguments[2] as int : null;
    return value is String ? value.substring(start, end) : (value as List).sublist(start, end);
  }

  static List<String> _split(String value, String separator) {
    ExecutionBudget? budget = ExecutionBudget.current;
    if (budget != null) {
      if (separator.isEmpty) {
        budget.checkLength(value.length);
      } else {
        int length = 1;
        budget.checkLength(length);
        for (Match _ in separator.allMatches(value)) {
          budget.checkLength(++length);
        }
      }
    }
    return value.split(separator);
  }

  static bool _bool(Object? value) {
    if (value is bool) {
      return value;
    }
    if (value == 1 || value == 0) {
      return value == 1;
    }
    if (value is String) {
      return bool.parse(value, caseSensitive: false);
    }
    throw ArgumentError('Expected a boolean, "true", "false", 0 or 1.');
  }

  static int _randomInteger(math.Random random, List<Object?> arguments) {
    int min = arguments.first as int;
    int max = arguments[1] as int;
    List<int> excluded = arguments.length == 3 ? (arguments[2] as List).cast<int>().where((value) => value >= min && value <= max).toSet().toList() : [];
    excluded.sort();
    int count = max - min + 1 - excluded.length;
    if (max < min || count <= 0) {
      throw ArgumentError('No integers available in this range.');
    }
    int value = min + random.nextInt(count);
    for (int skipped in excluded) {
      if (skipped > value) {
        break;
      }
      value++;
    }
    return value;
  }
}
