import 'package:scriny/src/utils/print/print.dart';

/// Prints an exception to the console.
void printException(Object? exception, [StackTrace? stackTrace]) {
  printToConsole(exception ?? 'An error occurred.');
  printToConsole(stackTrace ?? StackTrace.current);
}

/// Checks if two objects are equal, including nested and cyclic collections.
bool equalsDeep(Object? a, Object? b) {
  if (a is! List && a is! Map) {
    return a == b;
  }

  // A collection can occur more than once, paired with different collections.
  Map<Object, Set<Object>> compared = Map.identity();
  List<(Object, Object)> pending = [];
  bool compare(Object? left, Object? right) {
    if (left == null || right == null) {
      return left == right;
    }
    if ((left is List && right is List) || (left is Map && right is Map)) {
      if (!identical(left, right) && (compared[left] ??= Set.identity()).add(right)) {
        pending.add((left, right));
      }
      return true;
    }
    return left == right;
  }

  if (!compare(a, b)) {
    return false;
  }
  while (pending.isNotEmpty) {
    final (Object left, Object right) = pending.removeLast();
    if (left is List && right is List) {
      if (left.length != right.length) {
        return false;
      }
      for (int index = 0; index < left.length; index++) {
        if (!compare(left[index], right[index])) {
          return false;
        }
      }
    } else if (left is Map && right is Map) {
      if (left.length != right.length) {
        return false;
      }
      for (Object? key in left.keys) {
        if (!right.containsKey(key) || !compare(left[key], right[key])) {
          return false;
        }
      }
    }
  }
  return true;
}
