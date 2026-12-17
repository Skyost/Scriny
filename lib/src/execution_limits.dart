import 'dart:async';

/// Optional limits for a single execution. Omitted limits are unlimited.
class ExecutionLimits {
  /// Total number of loop iterations, including nested loops.
  final int? maxIterations;

  /// Maximum number of elements in an individual list or map.
  final int? maxCollectionLength;

  /// Creates a new set of limits.
  const ExecutionLimits({
    this.maxIterations,
    this.maxCollectionLength,
  });
}

/// Thrown when an execution would exceed a configured limit.
class ExecutionLimitException implements Exception {
  /// The name of the limit.
  final String limit;

  /// The maximum allowed value.
  final int maximum;

  /// Creates a new limit exception.
  const ExecutionLimitException(this.limit, this.maximum);

  @override
  String toString() => 'Execution limit exceeded ($limit = $maximum).';
}

/// Shares counters across all statements and functions in a synchronous run.
class ExecutionBudget {
  static final Object _key = Object();

  /// The current execution, if any limits have been configured.
  static ExecutionBudget? get current => Zone.current[_key] as ExecutionBudget?;

  final ExecutionLimits _limits;
  final ExecutionBudget? _parent;
  int _iterations = 0;

  ExecutionBudget._(this._limits, this._parent);

  /// Nested runs must also respect their caller's limits.
  static T run<T>(ExecutionLimits limits, T Function() action) {
    if ((limits.maxIterations ?? 0) < 0 || (limits.maxCollectionLength ?? 0) < 0) {
      throw ArgumentError('Execution limits cannot be negative.');
    }
    return runZoned(action, zoneValues: {_key: ExecutionBudget._(limits, current)});
  }

  /// Counts one execution of a loop body.
  void countIteration() {
    int? maximum = _limits.maxIterations;
    if (maximum != null && ++_iterations > maximum) {
      throw ExecutionLimitException('maxIterations', maximum);
    }
    _parent?.countIteration();
  }

  /// Checks the size of a collection before allocating or extending it.
  void checkLength(int length) {
    int? maximum = _limits.maxCollectionLength;
    if (maximum != null && length > maximum) {
      throw ExecutionLimitException('maxCollectionLength', maximum);
    }
    _parent?.checkLength(length);
  }

  /// Checks collections returned by the host.
  void checkValue(Object? value) {
    if (value is List) {
      checkLength(value.length);
    } else if (value is Map) {
      checkLength(value.length);
    }
  }

  /// Replacing an existing entry does not increase the length.
  void checkInsertion(Map map, Object? key) {
    if (!map.containsKey(key)) {
      checkLength(map.length + 1);
    }
  }
}
