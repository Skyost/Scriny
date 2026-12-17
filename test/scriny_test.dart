@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

void main() {
  group('Scriny interpreter', () {
    Future<ProcessResult> runScriny(List<String> arguments) => Process.run(
      Platform.resolvedExecutable,
      ['bin/scriny.dart', ...arguments],
    );

    test('runs a script from a file', () async {
      Directory directory = await Directory.systemTemp.createTemp('scriny');
      addTearDown(() => directory.delete(recursive: true));
      File file = await File('${directory.path}/script.scriny').writeAsString('return 42;');
      ProcessResult result = await runScriny(['--file=${file.path}']);
      expect(result.exitCode, 0);
      expect(result.stderr, isEmpty);
      expect(result.stdout, contains('Returned value : 42.'));
    });

    for (String option in ['code', 'string']) {
      test('runs an expression with --$option', () async {
        ProcessResult result = await runScriny(['--$option=6 * 7']);
        expect(result.exitCode, 0);
        expect(result.stdout, contains('Returned value : 42.'));
      });
    }

    test('checks syntax without executing statements', () async {
      ProcessResult result = await runScriny(['--check', '--code=print("executed"); return missing;']);
      expect(result.exitCode, 0);
      expect(result.stdout.toString().trim(), 'Syntax OK.');
    });

    test('reports the location of invalid syntax when checking a file', () async {
      Directory directory = await Directory.systemTemp.createTemp('scriny');
      addTearDown(() => directory.delete(recursive: true));
      File file = await File('${directory.path}/script.scriny').writeAsString('a = 1;\nb = 2 + ;');
      ProcessResult result = await runScriny(['--check', '--file=${file.path}']);
      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('Line 2, column 9'));
    });

    test('reports missing input', () async {
      ProcessResult result = await runScriny([]);
      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('No input provided.'));
    });

    test('reports a missing file without running other code', () async {
      ProcessResult result = await runScriny(['--file=missing.scriny', '--code=42']);
      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('does not exist'));
      expect(result.stdout, isEmpty);
    });

    test('reports invalid options without a stack trace', () async {
      ProcessResult result = await runScriny(['--unknown']);
      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('--unknown'));
      expect(result.stderr, isNot(contains('Unhandled exception')));
    });
  });
}
