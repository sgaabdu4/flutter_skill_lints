import 'dart:io';

import 'package:flutter_skill_lints/src/command/program.dart';

import 'kept_analysis.dart';

Future<void> main(List<String> arguments) async {
  exitCode = await runProgram(
    arguments,
    input: stdin,
    out: stdout,
    err: stderr,
    keep: keepAnalysis,
  );
}
