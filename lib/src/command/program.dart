import 'dart:io';

import 'package:flutter_skill_lints/src/command/run.dart';

Future<void> main(List<String> arguments) async {
  exit(await runProgram(arguments, input: stdin, out: stdout, err: stderr));
}

/// Leaves [input] unread when there are arguments, because the command refuses them.
Future<int> runProgram(
  List<String> arguments, {
  required Stream<List<int>> input,
  required IOSink out,
  required IOSink err,
}) async {
  final bytes = arguments.isEmpty
      ? await input.fold<List<int>>([], (bytes, chunk) => bytes..addAll(chunk))
      : const <int>[];
  final code = await runCommand(bytes, arguments: arguments, out: out, err: err);
  await out.flush();
  await err.flush();
  return code;
}
