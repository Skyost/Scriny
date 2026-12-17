<div align="center">
  <img src="https://github.com/Skyost/Scriny/raw/main/scriny.svg" alt="Scriny" width="120"/>
</div>

&nbsp;

**Scriny** is a tiny scripting language for Dart (it's actually the concatenation of "script" and "tiny").

[![Pub Likes](https://img.shields.io/pub/likes/scriny?style=flat-square)](https://pub.dev/packages/scriny/score)
[![Pub Points](https://img.shields.io/pub/points/scriny?style=flat-square)](https://pub.dev/packages/scriny/score)
[![MIT License](https://img.shields.io/badge/License-MIT-yellow.svg?style=flat-square)](#License)

## Features

* Evaluates simple mathematical expressions.
* Supports variables of type string, number, boolean, list, map, and null.
* Includes control structures (`if`, `else`, `for`, `while`, etc.).
* Allows custom top-level functions and variables.
* Inspects expressions without executing them.
* Supports read-only formulas and optional execution limits.

Scriny is already used in two of my projects :
- [Mathonaut](https://mathonaut.skyost.eu), for parsing and evaluating mathematical expressions.
- [Révise tes maths !](https://github.com/Skyost/ReviseTesMaths), for a similar purpose.

## Getting Started

Add Scriny to your project by following the instructions [here](https://pub.dev/packages/scriny/install).

## Usage

### Code

All the code examples below can be parsed using `ScrinyParser.parseProgram` and executed using
`run()`.

#### Mathematical expressions

This evaluates to `9` :

```
(2 + 1) * 3
```

This evaluates to `8` :

```
2^3
```

This evaluates to `true` :

```
2 == (1 + 1)
```

> [!NOTE]
> To negate a boolean, use the classic `!`. You can also use `!=` instead of `==`.

This evaluates to Dart’s `math.e` :

```
exp(1)
```

See [optional functions](#optional-functions) for additional math, statistics and random functions.

#### Variables

This returns `8` :

```
a = 10;
b = -2;
return a + b;
```

This throws an error :

```
a = 10;
b = -2;
delete a;
return a + b;
```

This returns `"Hello world !"` :

```
list = ["Hello"];
map = {"w": "world"};
return list[0] + " " + map["w"] + " !";
```

#### Control statements

This evaluates to `1` :

```
if (true) {
  return 1;
} else {
  return 2;
}
```

This prints `0` to `9` and returns `null` :

```
for (i in range(10)) {
  print(i);
}
```

> [!NOTE]
> If you don't return a value in your script, then `null` is returned.
> This is not the case for simple expressions (eg. `1 + 1` returns `2` once evaluated).

This returns `1998` :

```
n = 0;
while (true) {
  n = n + 1;
  if (n == 1998) {
    break;
  }
}
return n;
```

This returns `[2, 4]` :

```
list = [];
list = list + [1, 2, 3];
delete list[0];
list[1] = 4;
return list;
```

#### Maps, comments and strings

This script returns `"Total = 7"`.

```
/* Missing scores count as zero. */
scores = {"Ada": 4, "Lin": 3, "Jo": null};
total = 0;
for (name in scores) {
  total += scores[name] ?? 0; // Visit each original key once.
}
if (total == 0) {
  return "No points";
} else if (total == 1) {
  return "One point";
}
return "Total = ${total}";
```

* A loop over a map takes a snapshot of its keys in iteration order. You can add or remove entries in the loop.
* `a ?? b` evaluates `b` only when `a` is null. A missing map key returns null. An unknown variable still raises an error.
* `??=` assigns only to a null value. The arithmetic assignments `+=`, `-=`, `*=`, `/=`, `~/=`, `%=` and `^=` also work on list and map elements.
* Inside double quotes, `${expression}` inserts the result of an expression. Use `\${name}` for the literal text `${name}`.
  Scriny recognizes `\"`, `\\`, `\$`, `\n`, `\r`, `\t`, `\b` and `\f`. Other backslash sequences keep their original spelling.
  Use a raw Dart string when embedding Scriny source containing escapes or interpolation in Dart.

### Using Scriny from Dart

Import `package:scriny/scriny.dart`. The [runnable example](example/lib/main.dart) combines a formula and a script.

#### Inspecting a formula

```dart
EvaluationContext context = EvaluationContext()..setIdentifierValue('x', 3);
Expression formula = Expression.parse(
  'sqrt(x^2 + y^2)',
  options: const ParserOptions.readOnly(allowedFunctions: {'sqrt'}),
);
ExpressionAnalysis analysis = formula.analyze();
print(analysis.identifiers); // {x, y}
print(analysis.functions); // {sqrt}
print(analysis.missingIdentifiers(context)); // {y}
context.setIdentifierValue('y', 4);
print(formula.evaluate(context)); // 5.0
```

Analysis visits both branches of a conditional, including embedded expressions in strings.
`identifiers` excludes direct function names and variables that are only assigned.
`hasAssignments`, `hasDeletes` and `hasFunctionCalls` describe operations present in the source.
For individual queries, use `formula.identifiers`, `formula.functions` or `formula.missingIdentifiers(context)`.
For a custom traversal, extend `ExpressionVisitor` and call `formula.accept(visitor)`.

`ParserOptions.readOnly()` accepts a single expression and disables assignments, deletion and all function calls by default.
Only allow functions you trust. Dart callbacks can have side effects.
Use `ParserOptions` to configure `allowAssignments`, `allowDelete`, `allowStatements` and `allowedFunctions` independently.
An explicit set of function names also disables indirect calls and aliases.

#### Custom top-level variables and functions

```dart
EvaluationContext context = EvaluationContext(
  constants: {...EvaluationContext.defaultConstants, 'scale': 2},
  functions: [
    ...EvaluationContext.defaultFunctions,
    ...FunctionGroups.statistics,
    EvaluableFunction.unary('square', (num x) => x * x),
    EvaluableFunction.binary('repeat', (String text, int count) => text * count),
    EvaluableFunction.callback('count', (arguments) => arguments.length),
  ],
);
Program program = ScrinyParser.parseProgram(
  'scale * mean([square(2), square(3)])',
  evaluationContext: context,
);
print(program.run()); // 13.0
```

`unary` and `binary` check argument types and counts before calling Dart. For other signatures,
`callback` accepts `minimumArguments`, `maximumArguments` and `argumentsTypes`.

#### Optional functions

Add individual groups to the `functions` argument of `EvaluationContext` as shown above, or spread `...FunctionGroups.all()`
to enable all six. Include `...EvaluationContext.defaultFunctions` to keep the standard functions.

| Group | Functions |
| --- | --- |
| `FunctionGroups.mathematics` | `gcd(a, b)`, `lcm(a, b)`, `factorial(n)`, `log10(x)`, `log2(x)`, `clamp(x, min, max)` |
| `FunctionGroups.statistics` | `sum(list)`, `mean(list)`, `median(list)` |
| `FunctionGroups.random()` | `random()`, `randint(min, max, [excluded])`, `choice(list)`, `shuffle(list)` |
| `FunctionGroups.collections` | `sort(list)`, `reverse(list)`, `slice(listOrString, start, [end])`, `keys(map)`, `values(map)` |
| `FunctionGroups.strings` | `join(list, separator)`, `split(text, separator)`, `replace(text, from, to)`, `upper(text)`, `lower(text)`, `trim(text)` |
| `FunctionGroups.conversions` | `int(value)`, `double(value)`, `string(value)`, `bool(value)` |

* `randint` includes both bounds and accepts an optional list of integers to exclude. For repeatable draws, pass a seeded
  `Random` from `dart:math` to `FunctionGroups.random(Random(42))` or `FunctionGroups.all(generator: Random(42))`.
* `sort`, `reverse` and `shuffle` return copies. `slice` excludes the end index. `replace` replaces all literal matches.
* `factorial` accepts integers from 0 to 170 and uses floating point above 20. `sum([])` returns zero.
  `mean` and `median` require a nonempty list of numbers.
* `bool` accepts booleans, 0, 1 and the strings `"true"` and `"false"` in any letter case.

#### Execution limits

```dart
Program program = ScrinyParser.parseProgram('for (i in range(10)) { print(i); }');
program.run(
  limits: const ExecutionLimits(maxIterations: 10000, maxCollectionLength: 100000),
);
```

Each run starts a new counter shared by all its loops, including nested loops.
The collection limit applies to each list or map individually. Exceeding either limit throws
`ExecutionLimitException`. Omitted limits are unlimited. These checks do not isolate untrusted code,
bound total memory, limit string length or constrain arbitrary Dart callbacks.

### Interpreter

Scriny comes with a built-in interpreter ! If you have a Scriny script file, you can run it with :

```bash
dart run scriny --file=<path>
```

If your script consists of a single line, you can run it with :

```bash
dart run scriny --code="<your_code>"
```

Use `--check` with either input option to check syntax without running the script.

```bash
dart run scriny --check --file=example.scriny
```

A syntax error sets a nonzero exit code and displays the failing line and column.
In Dart, catch `ScrinyParseException` to read `line`, `column`, `sourceLine` and `failure.message`.

```text
Line 2, column 9
b = 2 + ;
        ^
Expected an expression.
```

## License

This project is licensed under the [MIT License](https://github.com/Skyost/Scriny/blob/main/LICENSE).

## Contributions

There are many ways you can contribute to this project :

* [Fork it](https://github.com/Skyost/Scriny/fork) on GitHub.
* [Submit an issue](https://github.com/Skyost/Scriny/issues/new/choose) for a feature request or bug report.
* [Donate](https://paypal.me/Skyost) to support the developer.
