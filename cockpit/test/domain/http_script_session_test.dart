import 'dart:io';
import 'dart:typed_data';

import 'package:cockpit/app/cockpit/domain/contracts/http_request_runner.dart';
import 'package:cockpit/app/cockpit/domain/entities/http_document.dart';
import 'package:cockpit/app/cockpit/domain/entities/http_response_result.dart';
import 'package:cockpit/app/cockpit/domain/exceptions/http_request_error.dart';
import 'package:cockpit/app/cockpit/domain/services/http_script_session.dart';
import 'package:cockpit/app/cockpit/ui/viewmodels/http_viewmodel.dart';
import 'package:cockpit/app/core/domain/result.dart';
import 'package:flutter_test/flutter_test.dart';

class _Transport implements HttpRequestRunner {
  _Transport({this.body = '{"token":"abc"}'});
  final String body;
  final sent = <HttpRequestSpec>[];

  @override
  Future<Result<HttpResponseResult, HttpRequestError>> send(
    HttpRequestSpec spec, {
    required String baseDir,
    Duration timeout = const Duration(seconds: 30),
    bool followRedirects = true,
  }) async {
    sent.add(spec);
    return Success(
      HttpResponseResult(
        statusCode: 200,
        reasonPhrase: 'OK',
        headers: [(name: 'Content-Type', value: 'application/json')],
        bodyBytes: Uint8List.fromList(body.codeUnits),
        elapsed: Duration.zero,
        requestLabel: spec.label,
      ),
    );
  }
}

void main() {
  test('faker é chamado no QuickJS antes de preparar a URL', () async {
    final doc = HttpDocument.parse('''
< {%
request.variables.set("id", faker.uuid());
request.variables.set("email", faker.internet.email());
%}
GET https://host/{{id}}?email={{email}}
''');
    final transport = _Transport();
    final result = await HttpScriptSession().run(
      transport,
      doc,
      doc.requests.single,
      baseDir: '.',
    );
    expect(result.failed, isFalse, reason: result.logs.join());
    expect(result.variables['id'], hasLength(36));
    expect(transport.sent.single.url, contains('%40'));
  });

  test(
    'executa arquivos grandes relativos e absolutos com a API e escopo compartilhados',
    () async {
      final dir = await Directory.systemTemp.createTemp('http-script-');
      addTearDown(() => dir.delete(recursive: true));
      await Directory('${dir.path}/scripts').create();
      final preFile = File('${dir.path}/scripts/pre request.js');
      await preFile.writeAsString(
        [
          'const prefix = request.environment.get("prefix");',
          for (var i = 0; i < 3000; i++) 'const value$i = $i;',
          'request.variables.set("id", prefix + value2999);',
          'client.log("large script");',
        ].join('\n'),
      );
      final postFile = File('${dir.path}/scripts/post.js');
      await postFile.writeAsString('''
client.global.set('token', response.body.token);
client.test('external status', () => client.assert(response.status === 200));
client.log(response.headers.valueOf('content-type'));
''');
      final doc = HttpDocument.parse('''
< "scripts/pre request.js"
< {% request.variables.set('suffix', prefix); %}
GET https://example.test/{{id}}/{{suffix}}
> ${postFile.path}
> {% client.log(client.global.get('token')); %}
''');
      final transport = _Transport();
      final session = HttpScriptSession();
      final result = await session.run(
        transport,
        doc,
        doc.requests.single,
        baseDir: dir.path,
        environment: {'prefix': 'item-'},
      );
      expect(result.failed, isFalse);
      expect(transport.sent.single.url, 'https://example.test/item-2999/item-');
      expect(result.tests.single.passed, isTrue);
      expect(result.logs, ['large script', 'application/json', 'abc']);
      expect(session.globals['token'], 'abc');

      // Cada execução lê a versão atual do arquivo, sem cache de código.
      await preFile.writeAsString(
        'const prefix = "updated"; request.variables.set("id", prefix);',
      );
      final rerun = await session.run(
        transport,
        doc,
        doc.requests.single,
        baseDir: dir.path,
      );
      expect(rerun.failed, isFalse);
      expect(transport.sent.last.url, 'https://example.test/updated/updated');
    },
  );

  test(
    'arquivo ausente falha na fase correta e preserva a resposta do pós-request',
    () async {
      final dir = await Directory.systemTemp.createTemp('http-script-errors-');
      addTearDown(() => dir.delete(recursive: true));
      final doc = HttpDocument.parse('''
### Missing pre
< ./missing-pre.js
GET https://example.test/pre
### Missing post
GET https://example.test/post
> ./missing-post.js
''');
      final transport = _Transport();
      final session = HttpScriptSession();
      final pre = await session.run(
        transport,
        doc,
        doc.requests.first,
        baseDir: dir.path,
      );
      expect(
        pre.scriptError,
        allOf(startsWith('Pre-request:'), contains('missing-pre.js')),
      );
      expect(transport.sent, isEmpty);
      final post = await session.run(
        transport,
        doc,
        doc.requests.last,
        baseDir: dir.path,
      );
      expect(
        post.scriptError,
        allOf(startsWith('Post-request:'), contains('missing-post.js')),
      );
      expect(post.response?.statusCode, 200);
      expect(transport.sent, hasLength(1));
    },
  );

  test(
    'erro JavaScript externo identifica o arquivo e interrompe scripts seguintes',
    () async {
      final dir = await Directory.systemTemp.createTemp('http-script-errors-');
      addTearDown(() => dir.delete(recursive: true));
      await File(
        '${dir.path}/broken.js',
      ).writeAsString('client.log("before"); throw new Error("stop here");');
      final doc = HttpDocument.parse('''
< ./broken.js
< {% request.variables.set('unexpected', 'ran'); %}
GET https://example.test/pre
''');
      final transport = _Transport();
      final result = await HttpScriptSession().run(
        transport,
        doc,
        doc.requests.single,
        baseDir: dir.path,
      );
      expect(
        result.scriptError,
        allOf(contains('broken.js'), contains('stop here')),
      );
      expect(result.logs, ['before']);
      expect(result.variables, isNot(contains('unexpected')));
      expect(transport.sent, isEmpty);
    },
  );

  test('parser keeps scripts separate from body and file import', () {
    final doc = HttpDocument.parse('''
### Upload
POST https://example.test
Content-Type: application/json

{"id": 1}
< {% request.variables.set('id', '2'); %}
> {% client.log(response.status); %}
''');
    final request = doc.requests.single;
    expect(request.body, '{"id": 1}');
    expect(request.bodyFile, isNull);
    expect(
      request.preScripts.single.code,
      contains("request.variables.set('id', '2')"),
    );
    expect(request.postScripts.single.code, contains('response.status'));
  });

  test('pre, post, tests and globals chain across requests', () async {
    final doc = HttpDocument.parse('''
@token = inline
### First
GET https://example.test/first
> {%
  client.global.set('token', response.body.token);
  client.log(response.headers.valueOf('CONTENT-TYPE'));
  client.test('status', () => client.assert(response.status === 200, 'bad status'));
%}

### Second
GET https://example.test/{{token}}/{{id}}
< {%
  request.variables.set('token', client.global.get('token'));
  request.variables.set('id', 42);
%}
''');
    final transport = _Transport();
    final session = HttpScriptSession();
    final first = await session.run(
      transport,
      doc,
      doc.requests.first,
      baseDir: '/tmp',
    );
    expect(first.failed, isFalse);
    expect(first.tests.single.passed, isTrue);
    expect(first.logs, ['application/json']);
    final second = await session.run(
      transport,
      doc,
      doc.requests.last,
      baseDir: '/tmp',
      environment: {'token': 'environment'},
    );
    expect(second.failed, isFalse);
    expect(transport.sent.last.url, 'https://example.test/abc/42');
  });

  test(
    'request.environment.get lê ambiente efetivo nos dois scripts',
    () async {
      final doc = HttpDocument.parse('''
### Users
< {%
  client.assert(request.environment.get('missing') === undefined);
  request.variables.set('pageLimit', request.environment.get('limit'));
%}
GET https://example.test/users?limit={{pageLimit}}
> {%
  client.test('environment', () =>
    client.assert(request.environment.get('limit') === '7'));
%}
''');
      final transport = _Transport();
      final result = await HttpScriptSession().run(
        transport,
        doc,
        doc.requests.single,
        baseDir: '/tmp',
        environment: {'limit': '20'},
        overrides: {'limit': '7'},
      );
      expect(result.failed, isFalse);
      expect(result.variables['pageLimit'], '7');
      expect(result.variables.containsKey('limit'), isFalse);
      expect(result.tests.single.passed, isTrue);
      expect(transport.sent.single.url, 'https://example.test/users?limit=7');
    },
  );

  test(
    'override de execução vence request.variables.set no pré-request',
    () async {
      final doc = HttpDocument.parse('''
@id = original
GET https://example.test/{{id}}
< {% request.variables.set('id', 'script'); %}
''');
      final transport = _Transport();
      await HttpScriptSession().run(
        transport,
        doc,
        doc.requests.single,
        baseDir: '/tmp',
        overrides: {'id': 'temporary'},
      );
      expect(transport.sent.single.url, 'https://example.test/temporary');
      expect(doc.variables['id'], 'original');
    },
  );

  test('variável criada no pré-request atualiza só sua seção', () async {
    const source = '''
### Primeiro
< {% request.variables.set('pageLimit', '7'); %}
GET https://example.test/users?limit={{pageLimit}}

### Segundo
GET https://example.test/other?limit={{pageLimit}}
''';
    final doc = HttpDocument.parse(source);
    final state = HttpTabState()..syncSource(source, doc.requests.length);
    expect(HttpDocument.unresolvedPlaceholders(source), hasLength(2));

    await state.runRequests(
      _Transport(),
      doc.requests,
      baseDir: '/tmp',
      document: doc,
      onlyIndex: 0,
    );
    expect(state.outcomes.first.requestVariables, {'pageLimit': '7'});
    expect(state.outcomes.last.requestVariables, isEmpty);
    final missing = HttpDocument.unresolvedPlaceholders(
      source,
      requestVariablesByIndex: {
        for (var i = 0; i < state.outcomes.length; i++)
          i: state.outcomes[i].requestVariables,
      },
    );
    expect(missing, hasLength(1));
    expect(missing.single.start, source.lastIndexOf('{{pageLimit}}'));
  });

  test('pre error prevents sending; failed test retains response', () async {
    final doc = HttpDocument.parse('''
### Pre
GET https://example.test/pre
< {% throw new Error('stop'); %}

### Post
GET https://example.test/post
> {% client.test('fails', () => client.assert(false, 'nope')); %}
''');
    final transport = _Transport();
    final session = HttpScriptSession();
    final pre = await session.run(
      transport,
      doc,
      doc.requests.first,
      baseDir: '/tmp',
    );
    expect(pre.scriptError, contains('stop'));
    expect(transport.sent, isEmpty);
    final post = await session.run(
      transport,
      doc,
      doc.requests.last,
      baseDir: '/tmp',
    );
    expect(post.response, isNotNull);
    expect(post.failed, isTrue);
    expect(post.tests.single.message, contains('nope'));
  });

  test('tests declared in pre-request scripts remain visible', () async {
    final doc = HttpDocument.parse('''
GET https://example.test/pre-test
< {% client.test('ready', () => client.assert(true)); %}
''');
    final result = await HttpScriptSession().run(
      _Transport(),
      doc,
      doc.requests.single,
      baseDir: '/tmp',
    );
    expect(result.tests.single.name, 'ready');
    expect(result.tests.single.passed, isTrue);
  });

  test('text response is exposed as a string to post scripts', () async {
    final doc = HttpDocument.parse('''
GET https://example.test/text
> {% client.test('text', () => client.assert(response.body === 'hello')); %}
''');
    final result = await HttpScriptSession().run(
      _Transport(body: 'hello'),
      doc,
      doc.requests.single,
      baseDir: '/tmp',
    );
    expect(result.tests.single.passed, isTrue);
  });

  test(
    'post script reads nested login token without changing the response',
    () async {
      final doc = HttpDocument.parse('''
POST https://example.test/signin

{"key":"sample"}
> {% client.global.set('accessToken', response.body.data.accessToken); %}
''');
      final session = HttpScriptSession();
      final login = await session.run(
        _Transport(body: '{"data":{"accessToken":"sample-token"}}'),
        doc,
        doc.requests.single,
        baseDir: '/tmp',
      );
      expect(login.failed, isFalse);
      expect(login.response, isNotNull);

      final next = HttpDocument.parse(
        'GET https://example.test/{{accessToken}}',
      );
      final transport = _Transport();
      await session.run(transport, next, next.requests.single, baseDir: '/tmp');
      expect(transport.sent.single.url, 'https://example.test/sample-token');
    },
  );

  test(
    'Run All waits for post script before resolving the next request',
    () async {
      const source = '''
### First
GET https://example.test/first
> {% client.global.set('runAllToken', response.body.token); %}

### Second
GET https://example.test/{{runAllToken}}
''';
      final doc = HttpDocument.parse(source);
      final transport = _Transport();
      final state = HttpTabState()..syncSource(source, doc.requests.length);
      await state.runRequests(
        transport,
        doc.requests,
        baseDir: '/tmp',
        document: doc,
      );
      expect(transport.sent.last.url, 'https://example.test/abc');
      expect(
        state.outcomes.every(
          (item) => item.status == HttpRequestRunStatus.success,
        ),
        isTrue,
      );
    },
  );
}
