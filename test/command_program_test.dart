import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_skill_lints/src/command/program.dart' as program;
import 'package:test/test.dart';

void main() {
  test('joins the chunks of the input into one request', () async {
    final result = await _run([], [utf8.encode('{"roots": '), utf8.encode('7}')]);

    expect(result.code, 2);
    expect(result.out, isEmpty);
    expect(result.err, contains('roots'));
  });

  test('refuses arguments and does not wait for the input', () async {
    var listened = false;
    final endless = Stream<List<int>>.multi((_) => listened = true);

    final result = await _runStream(['lib'], endless);

    expect(result.code, 2);
    expect(result.err, contains('takes no arguments'));
    expect(listened, isFalse);
  });

  test('ends with the code of a refused call', () async {
    addTearDown(() => exitCode = 0);

    await program.main(['lib']);

    expect(exitCode, 2);
  });
}

typedef _Result = ({int code, String out, String err});

Future<_Result> _run(List<String> arguments, List<List<int>> chunks) =>
    _runStream(arguments, Stream.fromIterable(chunks));

Future<_Result> _runStream(List<String> arguments, Stream<List<int>> input) async {
  final out = _Sink();
  final err = _Sink();
  final code = await program.runProgram(
    arguments,
    input: input,
    out: IOSink(out),
    err: IOSink(err),
  );
  return (code: code, out: utf8.decode(out.bytes), err: utf8.decode(err.bytes));
}

final class _Sink implements StreamConsumer<List<int>> {
  final bytes = <int>[];

  @override
  Future<void> addStream(Stream<List<int>> stream) => stream.forEach(bytes.addAll);

  @override
  Future<void> close() async {}
}
