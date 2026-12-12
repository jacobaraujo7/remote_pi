# Telemetry (plano 66): arquitetura interna

Base local, por workspace, do que os processos do workspace imprimem. O humano
vê casos agrupados na aba Telemetry (painel direito) e abre cada um numa aba do
pane central; o agente consulta a mesma base via `cockpit telemetry ...`.
Produção continua no Sentry/Datadog: isto é o loop de dev.

## Unidade: o run

`run` = a vida de um processo observado. Chave estável `(cwd, comando)` ou
`--name`/nome da task (`name:<label>`), o que permite comparar runs do mesmo
comando ao longo dos dias (é daí que saem `new` e `regressão`).

| Origem | Como entra | `source` |
|---|---|---|
| Task (`.cockpit/tasks.json`) | `PtyTaskRunner` abre a sessão antes do spawn, alimenta cada chunk, fecha com o exit code. Default ligado; `"telemetry": false` desliga | `task` |
| Terminal solto / Bash do agente | wrapper `cockpit telemetry <cmd>` (crate `cli/`, `telemetry.rs`): PTY aninhado com TTY, pipes sem TTY; manda linhas em lotes via socket (`telemetry-open/ingest/close`) | `wrapper` |
| Proxy HTTP | `.cockpit/telemetry.json` com `proxy` → run `name:proxy` por workspace | `wrapper` |

Nada é capturado automaticamente de terminais: a intenção é explícita (decisão
3 do plano). O Bash do Claude sai por pipe, fora do PTY, por isso o wrapper é a
única cobertura desse caso.

## Camadas

```
domain/
  entities/telemetry_{run,event,case}.dart      run, evento (LogRecord-like), caso + triagem
  contracts/telemetry_store.dart                 TelemetryStore, TelemetryStoreProvider, TelemetryQuery
  contracts/telemetry_line_parser.dart           parser incremental por run + config
  contracts/telemetry_ingest.dart                sessão de run, registro de workspace, notices, replay
data/telemetry/
  line_parser/{ansi,prefix_unwrap,frames,jsonl,telemetry_line_parser_impl}.dart
  fingerprint.dart  redaction.dart  telemetry_codec.dart
  telemetry_db.dart                              sqlite3 síncrono (DDL, FTS5, ring buffer, casos)
  sqlite_telemetry_store.dart                    TelemetryStore hospedando o TelemetryDb num Isolate
  telemetry_store_registry.dart                  um store por workspace em <applicationSupport>/telemetry/
  telemetry_ingest_impl.dart                     resolve workspace pelo cwd, sessão (chunks → linhas → lotes), dedup, OTLP sink, proxy
  vm_service_ingest.dart                         Dart VM Service (Logging, Flutter.Error, PauseException)
  otlp_receiver.dart                             OTLP/HTTP JSON em loopback, porta efêmera
  http_proxy.dart                                proxy local + replay
  telemetry_workspace_config.dart                .cockpit/telemetry.json
ui/
  widgets/telemetry_panel.dart                   modo do painel direito
  widgets/telemetry_case_view.dart               corpo da aba de caso
  session/telemetry_case_session.dart            aba (não persiste no layout)
  viewmodels/telemetry_viewmodel.dart            page-scoped; poll 2 s enquanto visível; blame
  viewmodels/telemetry_cli_handler.dart          verbos telemetry-* da CLI
```

## Parser (ordem fixa por linha)

1. Strip ANSI; tudo em alt-screen (`?1049h..l`) é descartado.
2. Unwrap de prefixos: `flutter: `, logcat, docker compose `svc | `, concurrently
   `[0] `, timestamps; extras do `telemetry.json` (`unwrap`).
3. JSON Lines: apelidos `level|severity|lvl` (níveis numéricos do pino),
   `msg|message`, `time|ts|timestamp`, `err|error|stack`, `service|name`,
   `trace_id`, `reqId`; o resto vira `attrs`.
4. Blocos de erro por runtime (Flutter `EXCEPTION CAUGHT`, `Another exception`,
   Dart `Unhandled exception`, Node, Python, Rust, Go, `flutter test [E]`, jest,
   pytest). Um bloco vira UM evento com `error{type,message,stack,frames}`.
5. Linha crua com severidade chutada (sem falso positivo em `0 errors`).

Conservador de propósito: ruído estruturado é pior que ruído cru.

## Fingerprint e casos

`sha1(type + mensagem normalizada + primeiro frame do projeto)`. A
normalização troca por `*` uuid/ulid, caminhos absolutos, strings entre aspas e
qualquer token com dígito. Caso = fingerprint dentro de uma chave de run.

Triagem por fingerprint (`open|resolved|ignored`, por humano ou agente):
`resolved` que reaparece depois da triagem volta `open` com `regression`;
`ignored` some da aba e da CLI (salvo `--include-ignored`); `clear` apaga
eventos, não regras. `new` = só aparece no run mais recente da chave.

## Base

`<applicationSupport>/telemetry/<workspaceId>.sqlite` (cache local, nunca no
repo, não segue o override de storage). WAL, FTS5 com fallback `LIKE`. Redação
de segredos na escrita (`Authorization`, cookies, `password|token|secret|apiKey`,
JWT, `Bearer`). Retenção: 256 MB / 7 dias, apagando runs encerrados mais
antigos primeiro (`vacuum`).

## Dedup stdout × VM Service × OTLP

A sessão guarda `fingerprint → última vez visto`; um erro com o mesmo
fingerprint dentro de 1,5 s conta uma vez (o `Flutter.Error` do VM Service é o
mesmo bloco que sai no console).

## Erros do próprio app (plano 68)

O Cockpit é também uma fonte: um run por boot (`source: app`, nome
"Cockpit"), num store fixo (`__cockpit__`, fora dos workspaces). O
`DiagnosticsLog` espelha nele o que os handlers globais capturam
(`FlutterError.onError`, `PlatformDispatcher.onError`, zona, isolates) e os
`warn` que os fallbacks do código passaram a emitir no lugar do antigo
`catch (_) {}` mudo. Frames `package:cockpit/` viram `lib/...` e são "do
projeto": fingerprint e location apontam pro nosso código.

Ligado só com **Settings → General → Developer mode** (desligado por
padrão: serve a quem mantém o app). Consulta: chip **Cockpit** no painel
Telemetry, ou `cockpit telemetry errors --app` (`--app` vale pra qualquer
verbo). Sem envio para fora.

## Métricas de performance (dev, opt-in)

`PerformanceDiagnostics` (`core/data/diagnostics/`) liga junto com o
**Developer mode** e grava eventos `info` no run do app. Ao iniciar pelo
terminal com `COCKPIT_PERF=1` (ou o alias `COCKPIT_PERF_DIAGNOSTICS=1`), a
coleta também pode gravar em lotes no arquivo
`cockpit-AAAA-MM-DD-perf-<pid>.log`, na pasta de diagnósticos. Cada linha
do arquivo leva o horário da amostra. As métricas usam nomes fixos e
campos numéricos. A coleta fica desligada por padrão e é local.

| Métrica | Campos | Como |
|---|---|---|
| `frame` | frames, jankFrames (> 16,7 ms), p95Us, maxUs | resumo por janela de 30 s |
| `slowFrame` | durationUs, buildUs, rasterUs | cada frame ≥ 50 ms |
| `eventLoop` | delayUs | watchdog de 1 s |
| `memory` | rssBytes | a cada 1 s (throttle) |
| `pty` | durationUs, pending, sources, processedChars, hiddenChars | amostra de um drain do scheduler; `hiddenChars` veio de terminais sem view ativa |
| `processScan` | durationUs, sessions | monitor de harness |
| `gitRefresh` | durationUs, active, queued, failed | painel SC |
| `boot` | durationUs | `start()` → workspace pronto |
| `restore` | durationUs, tabs | por workspace restaurado |
| `workspaceSwitch` / `tabSwitch` | durationUs | até o próximo frame pintado |
| `workspaceReadyFrame` | durationUs, tabs, cold | seleção → restore concluído e próximo frame; cold=1 na primeira ativação |
| `spawn` | durationUs, failed | `Process.start` do shell (exec, painéis) |
| `terminalOpen` | durationUs, tabs | criação síncrona da sessão, incluindo o início do gateway (o spawn remoto pode continuar depois) |
| `terminalFirstOutput` | durationUs | criação da sessão → primeiro lote de saída do PTY |
| `terminalOpenFrame` | durationUs, tabs | criação da sessão → callback pós-frame |
| `terminalDockFrame` | durationUs, tabs | encaixe de aba → callback pós-frame |
| `terminalResizeFrame` | durationUs, tabs | primeiro delta do divisor → callback pós-frame; deltas no mesmo frame são agrupados |
| `windowControl` | action, phase, durationUs | Windows: 1/2/3 = minimizar/maximizar/fechar; phase 0/1/2 = clique/conclusão/erro |

`cockpit telemetry perf [--run r_xx] [--metric m]` agrega P50/P95/máx por
campo. Baseline oficial: medido no `.dmg` instalado (nunca em `debug`, o JIT
distorce), registrado no plano 68.

## Push turn-aware (REMOVIDO em 2026-09-27)

O push da linha "telemetry: N new cases" no terminal do agente ao fim do
turno foi removido: o agente consulta a base quando quer.


`TelemetryIngest.notices` emite os fingerprints de erro de cada lote gravado.
O `CockpitViewModel` filtra os novos/regressões, enfileira por pane (wrapper:
o pane do run; task: os terminais do workspace com agente) e entrega UMA linha
quando o agente não está `working` (status hooks), com throttle de 30 s por
pane. Setting `telemetryPush` (General → "Notify agents about new errors").

## CLI

Ver `cli/text/telemetry_help.txt` e a seção Telemetry de `cli/text/skill.md`.
Saída JSON de uma linha, ids estáveis (`e_` caso, `ev_` evento, `r_` run),
teto de 16 KiB com `truncated` + `hint`.

## O que ainda não existe

- Remoto (plano 58): ingest/store no host via `cockpit-server` (o parser e o
  store precisam migrar pro `cockpit_core` antes).
- OTLP protobuf (só JSON hoje).
- Badge de erros na linha da task e na aba do terminal de origem.
- Sondas ao vivo (logpoints via CDP/VM Service) e waterfall de trace.

## Correlacionar operações locais de shell

O wrapper compartilhado `runShellCommand` registra `spawn`,
`shellFirstOutput` (primeiros bytes de stdout ou stderr, quando existem) e
`shellComplete`. `durationUs` mede desde o início da invocação; a conclusão
inclui a espera limitada para drenar os pipes. Falha de criação produz
`spawn` e `shellComplete` com `failed: 1`; timeout inclui `timedOut: 1`.

As três métricas carregam `invocation` (sequência local ao processo) e
`operation`, um ID fechado: 0 = não especificada, 1 = comando de `.panel`,
2 = `cockpit exec` local, 3 = benchmark. Não contêm comando, argumentos,
cwd, saída ou ambiente. A correlação deve incluir o run do app, pois a
sequência reinicia em cada processo. O buffer continua limitado a 256
amostras; uma janela intensa pode descartar as mais antigas.

O aviso de `slow shell spawn` mantém o limite de dois segundos e identifica
operação/invocação. Ele mede `Process.start`, não a execução do comando ou
isoladamente o carregamento do perfil do PowerShell.

Benchmark explícito, em Windows, sem reiniciar o app:

```sh
flutter test --no-pub tool/benchmark_shell_spawn_test.dart --reporter expanded
```

São vinte operações sequenciais e vinte em grupos de quatro, com o mesmo
perfil e comando inofensivo. Amostras e percentis de cada fase ficam em
`build/benchmarks/shell-spawn.json`. A execução usa o perfil carregado pela
política normal do app; não altera configurações nem atribui causa a um
perfil/antivírus pela simples presença de latência.
