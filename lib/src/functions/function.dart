import 'package:scriny/src/exceptions/argument_count.dart';
import 'package:scriny/src/exceptions/function_argument_type.dart';
import 'package:scriny/src/expressions/evaluation_context.dart';
import 'package:scriny/src/expressions/expression.dart';
import 'package:scriny/src/utils/type_acceptor.dart';

/// Represents an evaluable function.
abstract class EvaluableFunction {
  /// The function identifier.
  final String identifier;

  /// Creates a new function.
  const EvaluableFunction({
    required this.identifier,
  });

  /// Creates a function from a Dart callback and optional argument constraints.
  factory EvaluableFunction.callback(
    String identifier,
    Object? Function(List<Object?>) callback, {
    int minimumArguments,
    int? maximumArguments,
    List<TypeAcceptor> argumentsTypes,
  }) = _CallbackFunction;

  /// Creates a function with one typed parameter.
  static EvaluableFunction unary<T>(String identifier, Object? Function(T) callback) => EvaluableFunction.callback(
    identifier,
    (arguments) => callback(arguments.first as T),
    minimumArguments: 1,
    maximumArguments: 1,
    argumentsTypes: [TypeAcceptor.typed<T>()],
  );

  /// Creates a function with two typed parameters.
  static EvaluableFunction binary<T, U>(String identifier, Object? Function(T, U) callback) => EvaluableFunction.callback(
    identifier,
    (arguments) => callback(arguments.first as T, arguments[1] as U),
    minimumArguments: 2,
    maximumArguments: 2,
    argumentsTypes: [TypeAcceptor.typed<T>(), TypeAcceptor.typed<U>()],
  );

  /// The minimum number of arguments.
  int get minimumArguments => 0;

  /// The maximum number of arguments.
  int? get maximumArguments => null;

  /// The accepted argument types.
  List<TypeAcceptor> buildTypeAcceptorList(int argumentCount) => const [];

  /// Evaluates the current function.
  Object? evaluateAndRun(
    List<Expression> arguments,
    EvaluationContext evaluationContext,
  ) {
    if (arguments.length < minimumArguments || (maximumArguments != null && arguments.length > maximumArguments!)) {
      throw WrongArgumentCountException(
        minimumArguments,
        maximumArguments,
        arguments.length,
      );
    }
    List<TypeAcceptor> acceptedArgumentsTypes = buildTypeAcceptorList(
      arguments.length,
    );
    List<Object?> evaluatedArguments = [];
    for (int i = 0; i < arguments.length; i++) {
      Object? evaluationResult = arguments[i].evaluate(evaluationContext);
      TypeAcceptor? typeAcceptor = i >= acceptedArgumentsTypes.length ? null : acceptedArgumentsTypes[i];
      if (typeAcceptor != null && !typeAcceptor.accept(evaluationResult)) {
        throw FunctionArgumentTypeException(
          typeAcceptor,
          evaluationResult.runtimeType,
        );
      }
      evaluatedArguments.add(evaluationResult);
    }
    return run(evaluatedArguments);
  }

  /// Runs the current function with the evaluated arguments.
  Object? run(List<Object?> arguments);
}

/// An evaluable function backed by a callback.
class _CallbackFunction extends EvaluableFunction {
  final Object? Function(List<Object?>) _callback;
  final List<TypeAcceptor> _argumentsTypes;

  @override
  final int minimumArguments;

  @override
  final int? maximumArguments;

  _CallbackFunction(
    String identifier,
    this._callback, {
    this.minimumArguments = 0,
    this.maximumArguments,
    List<TypeAcceptor> argumentsTypes = const [],
  }) : _argumentsTypes = List.unmodifiable(argumentsTypes),
       super(identifier: identifier) {
    if (minimumArguments < 0 || (maximumArguments != null && maximumArguments! < minimumArguments)) {
      throw ArgumentError('Invalid argument count for $identifier.');
    }
  }

  @override
  List<TypeAcceptor> buildTypeAcceptorList(int argumentCount) => _argumentsTypes;

  @override
  Object? run(List<Object?> arguments) => _callback(arguments);
}

/// Represents a function that accepts a fixed number of arguments.
mixin FixedArgumentCount on EvaluableFunction {
  /// The number of arguments.
  int get argumentCount;

  /// The accepted argument types.
  List<TypeAcceptor> get argumentsTypes => List.generate(
    argumentCount,
    (_) => const NumberTypeAcceptor(),
    growable: false,
  );

  @override
  int get minimumArguments => argumentCount;

  @override
  int? get maximumArguments => argumentCount;

  @override
  List<TypeAcceptor> buildTypeAcceptorList(int argumentCount) => argumentsTypes;
}
