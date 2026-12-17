import 'dart:io';

import 'package:args/args.dart';
import 'package:scriny/scriny.dart';

/// Parses the provided content and executes it.
void main(List<String> args) {
  ArgParser parser = ArgParser();
  parser.addOption(
    'file',
    abbr: 'f',
    help: 'Opens a file, parses it and executes it.',
    valueHelp: 'path',
  );
  parser.addOption(
    'code',
    abbr: 'c',
    help: 'Parses the provided code and executes it.',
    valueHelp: 'code',
    aliases: ['string'],
  );
  parser.addFlag(
    'check',
    help: 'Checks the syntax without executing the script.',
    negatable: false,
  );
  parser.addFlag(
    'verbose',
    abbr: 'v',
    help: 'Prints stack traces when an error occurs.',
    defaultsTo: false,
    negatable: false,
  );
  parser.addFlag(
    'print-return',
    abbr: 'r',
    help: 'Prints the returned value.',
    defaultsTo: true,
  );
  parser.addFlag(
    'help',
    abbr: 'h',
    help: 'Prints this help message.',
    negatable: false,
  );
  ArgResults results;
  try {
    results = parser.parse(args);
  } on FormatException catch (ex) {
    stderr.writeln(ex.message);
    exitCode = -1;
    return;
  }
  if (results.flag('help')) {
    stdout.writeln(parser.usage);
    return;
  }

  try {
    String? content = results.option('code');
    String? path = results.option('file');
    if (path != null) {
      File file = File(path);
      if (!file.existsSync()) {
        stderr.writeln('File "$path" does not exist.');
        exitCode = -1;
        return;
      }
      content = file.readAsStringSync();
    }

    if (content == null) {
      stderr.writeln('No input provided.');
      exitCode = -1;
      return;
    }

    Program program = ScrinyParser.parseProgram(content);
    if (results.flag('check')) {
      stdout.writeln('Syntax OK.');
      return;
    }
    Object? value = program.run();
    if (results.flag('print-return')) {
      if (value == null) {
        stdout.writeln('Returned value is null.');
      } else {
        stdout.writeln('Returned value : $value.');
      }
    }
  } catch (ex, stacktrace) {
    stderr.writeln('An error occurred !');
    stderr.writeln(ex);
    if (results.flag('verbose')) {
      stderr.writeln(stacktrace);
    }
    exitCode = -2;
  }
}
