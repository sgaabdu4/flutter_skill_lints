import 'dart:io';

import 'package:flutter_skill_lints/src/command/run.dart';

Future<void> main(List<String> arguments) async {
  final input = arguments.isEmpty
      ? await stdin.fold<List<int>>([], (bytes, chunk) => bytes..addAll(chunk))
      : const <int>[];
  final code = await runCommand(input, arguments: arguments, out: stdout, err: stderr);
  await stdout.flush();
  await stderr.flush();
  exit(code);
}
