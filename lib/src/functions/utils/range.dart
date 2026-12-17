import 'package:scriny/src/execution_limits.dart';
import 'package:scriny/src/functions/function.dart';
import 'package:scriny/src/utils/type_acceptor.dart';

/// Represents the range function.
class RangeFunction extends EvaluableFunction {
  /// Creates a range function instance.
  const RangeFunction()
    : super(
        identifier: 'range',
      );

  @override
  int get minimumArguments => 1;

  @override
  int? get maximumArguments => 3;

  @override
  List<TypeAcceptor> buildTypeAcceptorList(int argumentCount) => [
    const NumberTypeAcceptor(),
    if (argumentCount >= 2) const NumberTypeAcceptor(),
    if (argumentCount >= 3) const NumberTypeAcceptor(),
  ];

  @override
  List<num> run(List<Object?> arguments) {
    num start = arguments.first as num;
    num stop;
    num step = 1;
    if (arguments.length >= 2) {
      stop = arguments[1] as num;
      if (arguments.length >= 3) {
        if (arguments[2] == 0) {
          throw ArgumentError('The third argument cannot be equal to zero.');
        }
        step = arguments[2] as num;
      }
    } else {
      stop = start;
      start = 0;
    }

    if (!start.isFinite || !stop.isFinite || !step.isFinite) {
      throw ArgumentError('The arguments of range must be finite numbers.');
    }

    ExecutionBudget? budget = ExecutionBudget.current;
    List<num> result = [];
    bool ascending = step > 0;
    num i = start;
    while (ascending ? i < stop : i > stop) {
      budget?.checkLength(result.length + 1);
      result.add(i);
      num next = i + step;
      // Rounding and integer overflow can prevent the loop from reaching its bound.
      if (ascending ? next <= i : next >= i) {
        throw ArgumentError('The step does not advance the range towards its bound.');
      }
      i = next;
    }

    return result;
  }
}
