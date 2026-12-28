import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:cockpit/app/cockpit/domain/contracts/http_request_runner.dart';
import 'package:cockpit/app/cockpit/domain/entities/http_document.dart';
import 'package:cockpit/app/cockpit/domain/entities/http_response_result.dart';
import 'package:cockpit/app/cockpit/domain/exceptions/http_request_error.dart';
import 'package:cockpit/app/core/domain/result.dart';
import 'package:flutter/foundation.dart';
import 'package:cockpit/app/cockpit/domain/services/http_faker.dart';
import 'package:path/path.dart' as p;
import 'package:quickjs_engine/quickjs_engine.dart';

class HttpScriptTest {
  const HttpScriptTest(this.name, this.passed, this.message);
  final String name;
  final bool passed;
  final String? message;
}

class HttpScriptExecution {
  const HttpScriptExecution({
    this.response,
    this.transportError,
    this.scriptError,
    this.variables = const {},
    this.logs = const [],
    this.tests = const [],
  });

  final HttpResponseResult? response;
  final HttpRequestError? transportError;
  final String? scriptError;
  final Map<String, String> variables;
  final List<String> logs;
  final List<HttpScriptTest> tests;
  bool get failed =>
      transportError != null ||
      scriptError != null ||
      response?.statusCode != null && response!.statusCode >= 400 ||
      tests.any((test) => !test.passed);
}

/// Estado de `client.global` durante a vida do app. Compartilhado pela aba e
/// pela CLI; nenhuma variável é gravada em disco.
class HttpScriptSession extends ChangeNotifier {
  static final HttpScriptSession shared = HttpScriptSession();
  final Map<String, String> _globals = {};

  Map<String, String> get globals => Map.unmodifiable(_globals);

  void _mergeGlobals(Map<String, String> values) {
    if (values.entries.every((entry) => _globals[entry.key] == entry.value)) {
      return;
    }
    _globals.addAll(values);
    notifyListeners();
  }

  Future<HttpScriptExecution> run(
    HttpRequestRunner transport,
    HttpDocument document,
    HttpRequestSpec request, {
    required String baseDir,
    Map<String, String> environment = const {},
    Map<String, String> overrides = const {},
    Duration timeout = const Duration(seconds: 30),
  }) async {
    // Apenas valores escritos pelo script entram no resultado. Overrides são
    // consultáveis, mas continuam em uma camada separada para poder restaurar.
    final vars = <String, String>{};
    final scriptEnvironment = <String, String>{...environment, ...overrides};
    final logs = <String>[];
    final tests = <HttpScriptTest>[];

    if (request.preScripts.isNotEmpty) {
      final pre = await _execute(
        request.preScripts,
        _globals,
        vars,
        baseDir: baseDir,
        environment: scriptEnvironment,
        overrides: overrides,
      );
      _mergeGlobals(pre.globals);
      vars.addAll(pre.variables);
      logs.addAll(pre.logs);
      tests.addAll(pre.tests);
      if (pre.error != null) {
        return HttpScriptExecution(
          scriptError: 'Pre-request: ${pre.error}',
          variables: Map.unmodifiable(vars),
          logs: logs,
          tests: tests,
        );
      }
    }

    final resolved = document.resolveRequest(
      request,
      environment: environment,
      globals: _globals,
      requestVariables: vars,
      overrides: overrides,
    );
    final sent = await transport.send(
      resolved,
      baseDir: baseDir,
      timeout: timeout,
    );
    switch (sent) {
      case Failure(:final error):
        return HttpScriptExecution(
          transportError: error,
          variables: Map.unmodifiable(vars),
          logs: logs,
          tests: tests,
        );
      case Success(:final value):
        if (request.postScripts.isNotEmpty) {
          Object? body = value.bodyText;
          try {
            body = jsonDecode(value.bodyText);
          } on FormatException {
            // Corpo textual permanece uma string.
          }
          final post = await _execute(
            request.postScripts,
            _globals,
            vars,
            baseDir: baseDir,
            environment: scriptEnvironment,
            overrides: overrides,
            response: {
              'body': body,
              'status': value.statusCode,
              'headers': {
                for (final h in value.headers) h.name.toLowerCase(): h.value,
              },
            },
          );
          _mergeGlobals(post.globals);
          vars.addAll(post.variables);
          logs.addAll(post.logs);
          tests.addAll(post.tests);
          return HttpScriptExecution(
            response: value,
            variables: Map.unmodifiable(vars),
            scriptError: post.error == null
                ? null
                : 'Post-request: ${post.error}',
            logs: logs,
            tests: tests,
          );
        }
        return HttpScriptExecution(
          response: value,
          variables: Map.unmodifiable(vars),
          logs: logs,
          tests: tests,
        );
    }
  }
}

typedef _ScriptResult = ({
  Map<String, String> globals,
  Map<String, String> variables,
  List<String> logs,
  List<HttpScriptTest> tests,
  String? error,
});

Future<_ScriptResult> _execute(
  List<HttpScriptSource> sources,
  Map<String, String> globals,
  Map<String, String> variables, {
  required String baseDir,
  Map<String, String> environment = const {},
  Map<String, String> overrides = const {},
  Map<String, Object?>? response,
}) async {
  final scripts = <({String code, String sourceUrl})>[];
  String? scriptPath;
  try {
    for (final source in sources) {
      final path = source.path;
      if (path == null) {
        scripts.add((code: source.code!, sourceUrl: 'request.http'));
      } else {
        final resolved = p.normalize(p.join(baseDir, path));
        scriptPath = resolved;
        scripts.add((
          code: await File(resolved).readAsString(),
          sourceUrl: resolved,
        ));
      }
    }
  } on FileSystemException catch (error) {
    return (
      globals: globals,
      variables: variables,
      logs: <String>[],
      tests: <HttpScriptTest>[],
      error: '$error',
    );
  } on FormatException catch (error) {
    return (
      globals: globals,
      variables: variables,
      logs: <String>[],
      tests: <HttpScriptTest>[],
      error: '$scriptPath: $error',
    );
  }
  final port = ReceivePort();
  final isolate = await Isolate.spawn(_scriptWorker, [
    port.sendPort,
    scripts,
    globals,
    variables,
    environment,
    overrides,
    response,
  ]);
  try {
    final raw = await port.first.timeout(const Duration(seconds: 2));
    final data = Map<String, dynamic>.from(raw as Map);
    return (
      globals: Map<String, String>.from(data['globals'] as Map? ?? {}),
      variables: Map<String, String>.from(data['variables'] as Map? ?? {}),
      logs: List<String>.from(data['logs'] as List? ?? []),
      tests: [
        for (final item in data['tests'] as List? ?? [])
          HttpScriptTest(
            '${(item as Map)['name']}',
            item['passed'] == true,
            item['message']?.toString(),
          ),
      ],
      error: data['error']?.toString(),
    );
  } on TimeoutException {
    return (
      globals: globals,
      variables: variables,
      logs: <String>[],
      tests: <HttpScriptTest>[],
      error: 'Script exceeded the 2 second time limit',
    );
  } finally {
    isolate.kill(priority: Isolate.immediate);
    port.close();
  }
}

void _scriptWorker(List<dynamic> args) {
  final send = args[0] as SendPort;
  final scripts = args[1] as List<({String code, String sourceUrl})>;
  final globals = args[2] as Map<String, String>;
  final variables = args[3] as Map<String, String>;
  final environment = args[4] as Map<String, String>;
  final overrides = args[5] as Map<String, String>;
  final response = args[6] as Map<String, Object?>?;
  final js = QuickJsRuntime2(
    memoryLimit: 64 * 1024 * 1024,
    stackSize: 512 * 1024,
  );
  try {
    js.onMessage('HttpFaker', (name) => HttpFaker.generators[name]?.call());
    final setup =
        '''
      globalThis.faker = {};
      for (const name of ${jsonEncode(HttpFaker.generators.keys.toList())}) {
        const parts = name.split('.').slice(1);
        const method = parts.pop();
        let target = globalThis.faker;
        for (const part of parts) target = target[part] ??= {};
        target[method] = () => sendMessage('HttpFaker', JSON.stringify(name));
      }
      globalThis.__state = {
        globals: ${jsonEncode(globals)}, variables: ${jsonEncode(variables)},
        environment: ${jsonEncode(environment)}, overrides: ${jsonEncode(overrides)},
        logs: [], tests: [], response: ${jsonEncode(response)}
      };
      const __value = value => typeof value === 'string' ? value :
        (value === undefined ? 'undefined' : JSON.stringify(value));
      globalThis.request = {
        variables: {
          set: (name, value) => { __state.variables[String(name)] = __value(value); },
          get: name => {
            const key = String(name);
            return Object.prototype.hasOwnProperty.call(__state.variables, key)
              ? __state.variables[key] : __state.overrides[key];
          }
        },
        environment: {get: name => __state.environment[String(name)]}
      };
      globalThis.client = {
        global: {
          set: (name, value) => { __state.globals[String(name)] = __value(value); },
          get: name => __state.globals[String(name)]
        },
        test: (name, fn) => { __state.tests.push({name: String(name), fn}); },
        assert: (condition, message) => {
          if (!condition) throw new Error(message || 'Assertion failed');
        },
        log: (...values) => __state.logs.push(values.map(__value).join(' '))
      };
      globalThis.console = {log: (...values) => client.log(...values)};
      if (__state.response !== null) {
        globalThis.response = {
          body: __state.response.body, status: __state.response.status,
          headers: {valueOf: name => __state.response.headers[String(name).toLowerCase()]}
        };
      }
    ''';
    final setupResult = js.evaluate(setup);
    if (setupResult.isError) throw StateError(setupResult.stringResult);
    String? error;
    for (final script in scripts) {
      final runResult = js.evaluate(script.code, sourceUrl: script.sourceUrl);
      if (runResult.isError) {
        error = '${script.sourceUrl}: ${runResult.stringResult}';
        break;
      }
    }
    final snapshot = js.evaluate('''
      const __results = __state.tests.map(test => {
        try { test.fn(); return {name: test.name, passed: true}; }
        catch (error) { return {name: test.name, passed: false, message: String(error)}; }
      });
      JSON.stringify({globals: __state.globals, variables: __state.variables,
        logs: __state.logs, tests: __results});
    ''');
    if (snapshot.isError) throw StateError(snapshot.stringResult);
    final data = jsonDecode(snapshot.stringResult) as Map<String, dynamic>;
    send.send({...data, 'error': error});
  } catch (error) {
    send.send({
      'globals': globals,
      'variables': variables,
      'logs': <String>[],
      'tests': <Object>[],
      'error': '$error',
    });
  } finally {
    js.dispose();
  }
}
