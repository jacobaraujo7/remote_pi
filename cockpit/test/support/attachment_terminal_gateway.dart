import 'dart:async';
import 'dart:convert';
import 'package:cockpit/app/cockpit/domain/contracts/terminal_gateway.dart';
import 'package:cockpit/app/core/domain/entities/terminal_profile.dart';

class AttachmentTerminalGateway extends TerminalGateway {
  final bytes = <int>[];
  final _output = StreamController<List<int>>();
  String get text => utf8.decode(bytes);
  void emitOutput(String text) => _output.add(utf8.encode(text));
  @override
  Stream<List<int>> get output => _output.stream;
  @override
  void write(List<int> data) => bytes.addAll(data);
  @override
  void start({
    required String workingDirectory,
    required TerminalProfile profile,
    int rows = 25,
    int columns = 80,
    Map<String, String> extraEnv = const {},
  }) {}
  @override
  void resize(int rows, int columns) {}
  @override
  void acknowledgeOutput() {}
  @override
  Future<void> kill() => _output.close();
}

class RecoverableAttachmentTerminalGateway extends AttachmentTerminalGateway
    implements RecoverableTerminalGateway {
  final _changes = StreamController<bool>.broadcast(sync: true);

  @override
  Stream<bool> get disconnectionChanges => _changes.stream;

  void disconnect() => _changes.add(true);
  void reconnect() => _changes.add(false);

  @override
  Future<void> kill() async {
    await _changes.close();
    await super.kill();
  }
}
