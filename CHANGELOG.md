# 📰 Scriny changelog

## v0.5.0
Released on December 17, 2026.

* **FEAT**: Add read-only expressions and configurable parser restrictions. ([#342866f](https://github.com/Skyost/Scriny/commit/342866f))
* **FEAT**: Chain else if branches and iterate over map keys in for loops. ([#c05ffdf](https://github.com/Skyost/Scriny/commit/c05ffdf))
* **FEAT**: Create typed unary, binary and variadic functions from Dart callbacks. ([#56ece2f](https://github.com/Skyost/Scriny/commit/56ece2f))
* **FEAT**: Evaluate the fallback of ?? only for null operands. ([#706a60b](https://github.com/Skyost/Scriny/commit/706a60b))
* **FEAT**: Inspect variables, function calls and mutations with expression visitors. ([#2f83727](https://github.com/Skyost/Scriny/commit/2f83727))
* **FEAT**: Limit loop iterations and collection sizes per program run. ([#e9beee0](https://github.com/Skyost/Scriny/commit/e9beee0))
* **FEAT**: Offer opt-in math, statistics, random, collection, string and conversion functions. ([#477c60c](https://github.com/Skyost/Scriny/commit/477c60c))
* **FEAT**: Parse line and block comments between tokens and report unclosed comments. ([#fd7e2b5](https://github.com/Skyost/Scriny/commit/fd7e2b5))
* **FEAT**: Show source diagnostics and check scripts without running them. ([#1eecd53](https://github.com/Skyost/Scriny/commit/1eecd53))
* **FEAT**: Support compound assignments and ??= with a single target evaluation. ([#aa2ce6f](https://github.com/Skyost/Scriny/commit/aa2ce6f))
* **FEAT**: Support escaped strings and interpolation in parsing, analysis and rendering. ([#cce42a4](https://github.com/Skyost/Scriny/commit/cce42a4))
* **BREAKING FIX**: Allow nullable member access results and concatenate differently typed lists. ([#fe677f7](https://github.com/Skyost/Scriny/commit/fe677f7))
* **FIX**: Check collection limits before delete returns a stored value. ([#c164c1b](https://github.com/Skyost/Scriny/commit/c164c1b))
* **FIX**: Compare cyclic lists and maps without overflowing the stack. ([#eb78cf0](https://github.com/Skyost/Scriny/commit/eb78cf0))
* **FIX**: Evaluate variable assignment values only once. ([#2f66912](https://github.com/Skyost/Scriny/commit/2f66912))
* **FIX**: Make expression and statement hashes consistent with structural equality. ([#d1c5b9b](https://github.com/Skyost/Scriny/commit/d1c5b9b))
* **FIX**: Match whole identifiers and keywords and preserve string contents. ([#500ba9f](https://github.com/Skyost/Scriny/commit/500ba9f))
* **FIX**: Preserve nested conditionals and scientific notation when parsing rendered expressions. ([#c87d0e9](https://github.com/Skyost/Scriny/commit/c87d0e9))
* **FIX**: Reject non-finite ranges and steps that stop making progress. ([#6d3b05c](https://github.com/Skyost/Scriny/commit/6d3b05c))
* **FIX**: Restore file execution and handle interpreter input errors. ([#97795d9](https://github.com/Skyost/Scriny/commit/97795d9))
* **FIX**: Restore loop variables when a for statement throws. ([#1f4505f](https://github.com/Skyost/Scriny/commit/1f4505f))
* **DOCS**: Demonstrate expression inspection, optional functions and limited scripts. ([#5ac2c4b](https://github.com/Skyost/Scriny/commit/5ac2c4b))
* **PERF**: Avoid a second lookup when reading non-null identifiers. ([#52eda6f](https://github.com/Skyost/Scriny/commit/52eda6f))
* **PERF**: Buffer rendered collections, calls and blocks and iterate over map entries once. ([#3919dc6](https://github.com/Skyost/Scriny/commit/3919dc6))
* **PERF**: Skip element checks for lists and maps with compatible types. ([#2df323c](https://github.com/Skyost/Scriny/commit/2df323c))
* **PERF**: Validate identifier names only when adding them to the context. ([#82a6313](https://github.com/Skyost/Scriny/commit/82a6313))
* **STYLE**: Format the example with Dart 3.14. ([#94ec562](https://github.com/Skyost/Scriny/commit/94ec562))

## v0.4.1
Released on June 2, 2026.

* **FEAT**: Added `verbose` flag and renamed `string` option to `code`. ([#77f2ad6](https://github.com/Skyost/Scriny/commit/77f2ad6))
* **FEAT**: Implemented short-circuit evaluation for logical AND and OR operators. ([#5d2c3f3](https://github.com/Skyost/Scriny/commit/5d2c3f3))
* **CHORE**: Update SDK and dependency constraints. ([#ba9bfda](https://github.com/Skyost/Scriny/commit/ba9bfda))
* **REFACTOR**: Added `ScrinyParseException` and improved parser error reporting. ([#7d14d1c](https://github.com/Skyost/Scriny/commit/7d14d1c))

## v0.4.0
Released on December 6, 2025.

* **BREAKING FEAT**: Added a ternary conditional operator. ([#cd11f70](https://github.com/Skyost/Scriny/commit/cd11f70))
* **FEAT**: Added support for rendering ternary expressions. ([#9fb04c4](https://github.com/Skyost/Scriny/commit/9fb04c4))

## v0.3.1
Released on September 2, 2025.

* **FIX**: Now correctly rendering literals. ([#8c902af](https://github.com/Skyost/Scriny/commit/8c902af))

## v0.3.0
Released on August 5, 2025.

* **FIX**: Fixed a bug in the `scriny` utility. ([#03866d3](https://github.com/Skyost/Scriny/commit/03866d3))
* **BREAKING REFACTOR**: Added an `ExpressionRenderer`. ([#0496c27](https://github.com/Skyost/Scriny/commit/0496c27))
* **BREAKING REFACTOR**: Merged `variables` and `functions` in `EvaluationContext`. ([#7fc916b](https://github.com/Skyost/Scriny/commit/7fc916b))
* **BREAKING REFACTOR**: Renamed `run` into `scriny`. ([#ab1d46f](https://github.com/Skyost/Scriny/commit/ab1d46f))
* **REFACTOR**: Removed remaining Flutter dependencies and migrated from `version` to `release`. ([#69a1625](https://github.com/Skyost/Scriny/commit/69a1625))

## v0.2.2
Released on Jul 28, 2025.

* **FEAT** : Now supporting Flutter web. ([#3e65dc3](https://github.com/Skyost/Scriny/commit/3e65dc3))
* **CHORE** : Updated the formatter rules to match pub.dev requirements. ([#91419e0](https://github.com/Skyost/Scriny/commit/91419e0))

## v0.2.1
Released on Jul 24, 2025.

* **BREAKING FEAT** : Added an `AssociativeBinaryExpression` class. ([#80e4aac](https://github.com/Skyost/Scriny/commit/80e4aac))
* **FIX** : Now checking if provided identifiers are valid. ([#a2cb56c](https://github.com/Skyost/Scriny/commit/a2cb56c))
* **FIX** : Now correctly exporting required classes. ([#4d09b96](https://github.com/Skyost/Scriny/commit/4d09b96))
* **BREAKING CHORE** : Now validating names and values in the `EvaluationContext` class. ([#3603fb4](https://github.com/Skyost/Scriny/commit/3603fb4))

## v0.1.1
Released on Jul 23, 2025.

* **FIX** : Now correctly exporting the required classes. ([#b3a18f2](https://github.com/Skyost/Scriny/commit/b3a18f2))

## v0.1.0
Released on Jul 23, 2025.
