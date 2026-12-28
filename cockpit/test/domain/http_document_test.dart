import 'package:cockpit/app/cockpit/domain/entities/http_document.dart';
import 'package:flutter_test/flutter_test.dart';

const _source = '''
@baseUrl = https://api.example.com
@token = abc123
@usersUrl = {{baseUrl}}/users

### Listar usuários
# só um comentário
GET {{usersUrl}}?page=1
Accept: application/json
Authorization: Bearer {{token}}

### Criar usuário
POST {{baseUrl}}/users
Content-Type: application/json

{
  "name": "Jacob",
  "note": "# isto não é comentário"
}

### Upload
PUT {{baseUrl}}/users/1
< ./body.json
''';

void main() {
  test('preserva escapes, + de espaço e erros em placeholders desconhecidos', () {
    const source =
        'POST https://host?a=x+y&b={{missing}}\nContent-Type: application/x-www-form-urlencoded\n\na=x+y\nb=%2b\nc={{faker.uuid}}';
    final doc = HttpDocument.parse(source);
    final request = doc.resolveRequest(doc.requests.single);
    expect(request.url, 'https://host?a=x+y&b={{missing}}');
    expect(request.body, startsWith('a=x+y&b=%2b&c='));
    expect(HttpDocument.unresolvedIn(request), ['missing']);
    expect(HttpDocument.unresolvedPlaceholders(source).single.name, 'missing');
  });

  test('codifica segmentos, query e form sem alterar a fonte', () {
    final doc = HttpDocument.parse('''
@base = https://example.test:8080
POST {{base}}/São Paulo
  /{{id}}
  ?a b={{id}}
  &x=100%&x=%2F
Content-Type: Application/X-Www-Form-Urlencoded; charset=utf-8

grant_type=client_credentials
  &client_secret={{id}}
  &scope=ação livre
  &a=%20%2B
''');
    final spec = doc.requests.single;
    const id = 'A/B &+#=é%2F';
    const encoded = 'A%2FB%20%26%2B%23%3D%C3%A9%2F';
    final result = doc.resolveRequest(spec, environment: {'id': id});
    expect(
      result.url,
      'https://example.test:8080/S%C3%A3o%20Paulo/$encoded?a%20b=$encoded&x=100%25&x=%2F',
    );
    expect(
      result.body,
      'grant_type=client_credentials&client_secret=${encoded.replaceAll('%20', '+')}&scope=a%C3%A7%C3%A3o+livre&a=%20%2B',
    );
    expect(spec.body, contains('\n  &client_secret={{id}}'));
  });
  test('mantém corpos literais e versão HTTP fora da URL', () {
    for (final type in ['application/json', 'application/xml']) {
      final doc = HttpDocument.parse(
        'POST https://host/a b HTTP/1.1\nContent-Type: $type\n\nx={{x}}\n&y=2',
      );
      final r = doc.resolveRequest(
        doc.requests.single,
        environment: {'x': 'a b/c'},
      );
      expect(r.url, 'https://host/a%20b');
      expect(r.body, 'x=a b/c\n&y=2');
    }
  });
  test('faker gera por execução e reutiliza variáveis declaradas', () {
    final doc = HttpDocument.parse('''
@id = {{faker.uuid}}
POST https://host/{{id}}?email={{faker.internet.email}}
X-ID: {{id}}

{{id}} {{faker.person.fullName}}
''');
    HttpRequestSpec run() => doc.resolveRequest(doc.requests.single);
    final r = run();
    final id = r.headers.single.value;
    expect(id, hasLength(36));
    expect(r.url, contains('/$id?email='));
    expect(r.url, contains('%40'));
    expect(r.body, startsWith('$id '));
    expect(HttpDocument.unresolvedIn(r), isEmpty);
    expect(run().headers.single.value, isNot(id));
  });

  test('scripts externos e inline mantêm ordem sem contaminar o body', () {
    final doc = HttpDocument.parse('''
### Upload
< "scripts/pre request.js"
< {% request.variables.set('id', 42); %}
< ./another.cjs
POST https://example.test/{{id}}
Content-Type: application/json

{"id": 1}
> ./scripts/check.mjs
> {% client.log(response.status); %}
> './scripts/last check.js'
### Next
GET https://example.test/next
''');
    final request = doc.requests.first;
    expect(request.startLine, 0);
    expect(request.preScripts, [
      (code: null, path: 'scripts/pre request.js'),
      (code: "request.variables.set('id', 42);", path: null),
      (code: null, path: './another.cjs'),
    ]);
    expect(request.postScripts.map((s) => s.path), [
      './scripts/check.mjs',
      null,
      './scripts/last check.js',
    ]);
    expect(request.body, '{"id": 1}');
    expect(request.bodyFile, isNull);
    final resolved = doc.resolveRequest(
      request,
      requestVariables: {'id': '42'},
    );
    expect(resolved.preScripts, request.preScripts);
    expect(resolved.postScripts, request.postScripts);
    expect(doc.requests.last.preScripts, isEmpty);
    expect(doc.requests.last.postScripts, isEmpty);
  });

  test('pre-request externo faz parte da faixa antes do verbo', () {
    final doc = HttpDocument.parse('< ./pre.js\nGET https://example.test');
    expect(doc.requests.single.startLine, 0);
    expect(doc.requests.single.requestLine, 1);
  });

  test('importação de body JavaScript após o verbo continua sendo body', () {
    final request = HttpDocument.parse(
      'POST https://example.test\n< ./body.js',
    ).requests.single;
    expect(request.bodyFile, './body.js');
    expect(request.preScripts, isEmpty);
    expect(request.postScripts, isEmpty);
  });

  group('parse', () {
    final doc = HttpDocument.parse(_source);

    test('lê as variáveis do arquivo', () {
      expect(doc.variables, {
        'baseUrl': 'https://api.example.com',
        'token': 'abc123',
        'usersUrl': '{{baseUrl}}/users',
      });
    });

    test('separa os requests pelo ### e guarda o nome', () {
      expect(doc.requests.map((r) => r.name), [
        'Listar usuários',
        'Criar usuário',
        'Upload',
      ]);
      expect(doc.requests.map((r) => r.method), ['GET', 'POST', 'PUT']);
      expect(doc.requests.map((r) => r.requestLine), [6, 11, 20]);
    });

    test('headers ficam na ordem, sem o body', () {
      final r = doc.requests.first;
      expect(r.headers, [
        (name: 'Accept', value: 'application/json'),
        (name: 'Authorization', value: 'Bearer {{token}}'),
      ]);
      expect(r.body, isNull);
    });

    test('body literal preserva # interno e corta linhas em branco do fim', () {
      final r = doc.requests[1];
      expect(
        r.body,
        '{\n  "name": "Jacob",\n  "note": "# isto não é comentário"\n}',
      );
    });

    test('< arquivo vira bodyFile, não body', () {
      final r = doc.requests[2];
      expect(r.bodyFile, './body.json');
      expect(r.body, isNull);
    });
  });

  test('interpola variáveis, inclusive entre si', () {
    final doc = HttpDocument.parse(_source);
    final r = doc.resolveRequest(doc.requests.first);
    expect(r.url, 'https://api.example.com/users?page=1');
    expect(r.headers.last.value, 'Bearer abc123');
    expect(HttpDocument.unresolvedIn(r), isEmpty);
  });

  test('parâmetros em linhas seguintes compõem a URL sem virar body', () {
    const source = '''@baseUrl = https://shop.example
GET {{baseUrl}}/api/products
    ?page=1
    &pageSize=20
    &category=electronics
    &sortBy=price
    &sortOrder=asc
    &includeInactive=false
Accept: application/json
''';
    final document = HttpDocument.parse(source);
    final request = document.requests.single;
    expect(
      request.url,
      '{{baseUrl}}/api/products?page=1&pageSize=20&category=electronics&sortBy=price&sortOrder=asc&includeInactive=false',
    );
    expect(request.body, isNull);
    expect(request.headers.single.name, 'Accept');
    expect(
      document.resolveRequest(request).url,
      'https://shop.example/api/products?page=1&pageSize=20&category=electronics&sortBy=price&sortOrder=asc&includeInactive=false',
    );
  });

  test('parâmetros no body não alteram a URL', () {
    final document = HttpDocument.parse(
      'POST https://example.test/x\n\n?page=1\n&size=2\n',
    );
    final request = document.requests.single;
    expect(request.url, 'https://example.test/x');
    expect(request.body, '?page=1\n&size=2');
  });

  test('variável desconhecida sobra intacta e é reportada', () {
    final doc = HttpDocument.parse('GET https://a.b/{{missing}}\n');
    final r = doc.resolveRequest(doc.requests.single);
    expect(r.url, 'https://a.b/{{missing}}');
    expect(HttpDocument.unresolvedIn(r), ['missing']);
  });

  test('ambiente resolve placeholders e variável local pode sobrescrever', () {
    final doc = HttpDocument.parse(
      '@host = https://local.example\nGET {{host}}/x?token={{token}}\n',
    );
    final resolved = doc.resolveRequest(
      doc.requests.single,
      environment: {'host': 'https://env.example', 'token': 'secret'},
    );
    expect(resolved.url, 'https://local.example/x?token=secret');
    expect(HttpDocument.unresolvedIn(resolved), isEmpty);
  });

  test(
    'sobrescrita temporária vence ambiente, global, @ e variável de script',
    () {
      final doc = HttpDocument.parse('''
@host = https://local.example
@path = {{host}}/items
GET {{path}}/{{id}}
X-Token: {{token}}

{"enabled": {{enabled}}}
''');
      final overrides = {
        'host': 'https://temporary.example',
        'id': '42',
        'token': 'temporary',
        'enabled': 'true',
      };
      final resolved = doc.resolveRequest(
        doc.requests.single,
        environment: {'host': 'https://environment.example', 'id': '1'},
        globals: {'token': 'global'},
        requestVariables: {'id': '2'},
        overrides: overrides,
      );
      expect(resolved.url, 'https://temporary.example/items/42');
      expect(resolved.headers.single.value, 'temporary');
      expect(resolved.body, '{"enabled": true}');
      expect(
        doc.interpolate('{{path}}', overrides: overrides),
        'https://temporary.example/items',
      );
      expect(doc.variables['host'], 'https://local.example');
    },
  );

  test('variável indefinida aceita override vazio e volta a undefined', () {
    const source = 'GET https://example.test/{{missing}}';
    final doc = HttpDocument.parse(source);
    expect(HttpDocument.unresolvedPlaceholders(source), hasLength(1));
    expect(
      HttpDocument.unresolvedPlaceholders(source, overrides: {'missing': ''}),
      isEmpty,
    );
    expect(
      doc.resolveRequest(doc.requests.single, overrides: {'missing': ''}).url,
      'https://example.test/',
    );
    expect(
      doc.resolveRequest(doc.requests.single).url,
      contains('{{missing}}'),
    );
  });

  test('destaca apenas placeholders sem valor, fora de comentários', () {
    const source = '// {{comentario}}\nGET {{host}}/x?token={{token}}\n';
    final missing = HttpDocument.unresolvedPlaceholders(
      source,
      environment: {'host': 'https://example.com'},
    );
    expect(missing.map((m) => m.name), ['token']);
    expect(
      source.substring(missing.single.start, missing.single.end),
      '{{token}}',
    );
  });

  test('variáveis do script resolvem só a seção que foi executada', () {
    const source = '''
### Primeira
GET https://example.test/users?limit={{pageLimit}}

### Segunda
GET https://example.test/other?limit={{pageLimit}}
''';
    final missing = HttpDocument.unresolvedPlaceholders(
      source,
      requestVariablesByIndex: {
        0: {'pageLimit': '7'},
      },
    );
    expect(
      HttpDocument.parse(
        source,
      ).interpolate('{{pageLimit}}', requestVariables: {'pageLimit': '7'}),
      '7',
    );
    expect(missing.map((item) => item.name), ['pageLimit']);
    expect(
      source.substring(missing.single.start, missing.single.end),
      '{{pageLimit}}',
    );
    expect(missing.single.start, source.lastIndexOf('{{pageLimit}}'));
    expect(HttpDocument.unresolvedPlaceholders(source), hasLength(2));
  });

  test('globais de outra request resolvem placeholders em outro arquivo', () {
    const source = 'GET https://example.test/{{accessToken}}/{{missing}}\n';
    final missing = HttpDocument.unresolvedPlaceholders(
      source,
      globals: {'accessToken': 'token-from-login'},
    );
    expect(missing.map((item) => item.name), ['missing']);

    final document = HttpDocument.parse(source);
    final resolved = document.resolveRequest(
      document.requests.single,
      globals: {'accessToken': 'token-from-login'},
    );
    expect(resolved.url, 'https://example.test/token-from-login/{{missing}}');
  });

  test('casa o cursor com o request corrente', () {
    final doc = HttpDocument.parse(_source);
    expect(doc.requestIndexAtLine(0), 0); // preâmbulo cai no primeiro
    expect(doc.requestIndexAtLine(6), 0);
    expect(doc.requestIndexAtLine(12), 1);
    expect(doc.requestIndexAtLine(_source.split('\n').length - 2), 2);
  });

  test('arquivo de um request só, sem ###', () {
    final doc = HttpDocument.parse('POST https://a.b\nX-A: 1\n\nhello\n');
    final r = doc.requests.single;
    expect(r.method, 'POST');
    expect(r.headers.single, (name: 'X-A', value: '1'));
    expect(r.body, 'hello');
    expect(r.label, 'POST https://a.b');
    expect(r.requestLine, 0);
  });

  test('arquivo vazio ou só comentário não vira request', () {
    expect(HttpDocument.parse('').requests, isEmpty);
    expect(HttpDocument.parse('# nada aqui\n\n').requests, isEmpty);
  });

  test('# @name nomeia o request sem ###', () {
    final doc = HttpDocument.parse('# @name login\nPOST https://a.b/login\n');
    expect(doc.requests.single.name, 'login');
  });

  test('versão HTTP/1.1 na request-line é aceita e descartada', () {
    final doc = HttpDocument.parse('GET https://a.b/x HTTP/1.1\n');
    expect(doc.requests.single.url, 'https://a.b/x');
  });
}
