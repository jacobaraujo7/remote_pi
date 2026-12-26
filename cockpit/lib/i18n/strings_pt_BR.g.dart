///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'strings.g.dart';

// Path: <root>
class TranslationsPtBr extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsPtBr({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.ptBr,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <pt-BR>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsPtBr _root = this; // ignore: unused_field

	@override 
	TranslationsPtBr $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsPtBr(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$core$pt_BR core = _Translations$core$pt_BR._(_root);
	@override late final _Translations$common$pt_BR common = _Translations$common$pt_BR._(_root);
	@override late final _Translations$cockpit$pt_BR cockpit = _Translations$cockpit$pt_BR._(_root);
	@override late final _Translations$settings$pt_BR settings = _Translations$settings$pt_BR._(_root);
	@override late final _Translations$automation$pt_BR automation = _Translations$automation$pt_BR._(_root);
	@override late final _Translations$fileOperation$pt_BR fileOperation = _Translations$fileOperation$pt_BR._(_root);
	@override late final _Translations$graphSubagent$pt_BR graphSubagent = _Translations$graphSubagent$pt_BR._(_root);
	@override late final _Translations$graphView$pt_BR graphView = _Translations$graphView$pt_BR._(_root);
	@override late final _Translations$theme$pt_BR theme = _Translations$theme$pt_BR._(_root);
	@override late final _Translations$workspaceView$pt_BR workspaceView = _Translations$workspaceView$pt_BR._(_root);
	@override late final _Translations$terminalAttachment$pt_BR terminalAttachment = _Translations$terminalAttachment$pt_BR._(_root);
	@override late final _Translations$orchestration$pt_BR orchestration = _Translations$orchestration$pt_BR._(_root);
}

// Path: core
class _Translations$core$pt_BR extends Translations$core$en {
	_Translations$core$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override late final _Translations$core$clipboard$pt_BR clipboard = _Translations$core$clipboard$pt_BR._(_root);
	@override late final _Translations$core$bootstrapError$pt_BR bootstrapError = _Translations$core$bootstrapError$pt_BR._(_root);
	@override late final _Translations$core$macosNotifications$pt_BR macosNotifications = _Translations$core$macosNotifications$pt_BR._(_root);
	@override late final _Translations$core$appErrorView$pt_BR appErrorView = _Translations$core$appErrorView$pt_BR._(_root);
	@override late final _Translations$core$errorReportDialog$pt_BR errorReportDialog = _Translations$core$errorReportDialog$pt_BR._(_root);
	@override late final _Translations$core$windowControls$pt_BR windowControls = _Translations$core$windowControls$pt_BR._(_root);
	@override late final _Translations$core$crash$pt_BR crash = _Translations$core$crash$pt_BR._(_root);
	@override late final _Translations$core$menu$pt_BR menu = _Translations$core$menu$pt_BR._(_root);
}

// Path: common
class _Translations$common$pt_BR extends Translations$common$en {
	_Translations$common$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get cancel => 'Cancelar';
	@override String get confirm => 'Confirmar';
	@override String get create => 'Criar';
	@override String get gotIt => 'Entendi';
	@override String get save => 'Salvar';
	@override String get close => 'Fechar';
	@override String get delete => 'Excluir';
	@override String get done => 'Concluído';
	@override String get add => 'Adicionar';
	@override String get test => 'Testar';
	@override String get ok => 'OK';
	@override String get loading => 'Carregando…';
	@override String get checking => 'Verificando…';
	@override String get remove => 'Remover';
	@override String get restart => 'Reiniciar';
	@override String get settings => 'Configurações';
	@override String get send => 'Enviar';
	@override String get open => 'Abrir';
	@override String get dismiss => 'Dispensar';
	@override String get report => 'Reportar';
	@override String get copyCode => 'Copiar código';
	@override String get search => 'Buscar';
	@override String get noResults => 'Nenhum resultado';
}

// Path: cockpit
class _Translations$cockpit$pt_BR extends Translations$cockpit$en {
	_Translations$cockpit$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override late final _Translations$cockpit$confirmDialog$pt_BR confirmDialog = _Translations$cockpit$confirmDialog$pt_BR._(_root);
	@override late final _Translations$cockpit$neovim$pt_BR neovim = _Translations$cockpit$neovim$pt_BR._(_root);
	@override late final _Translations$cockpit$worktreeCreateDialog$pt_BR worktreeCreateDialog = _Translations$cockpit$worktreeCreateDialog$pt_BR._(_root);
	@override late final _Translations$cockpit$branchSwitchDialog$pt_BR branchSwitchDialog = _Translations$cockpit$branchSwitchDialog$pt_BR._(_root);
	@override late final _Translations$cockpit$commitMessageDialog$pt_BR commitMessageDialog = _Translations$cockpit$commitMessageDialog$pt_BR._(_root);
	@override late final _Translations$cockpit$tasksPanel$pt_BR tasksPanel = _Translations$cockpit$tasksPanel$pt_BR._(_root);
	@override late final _Translations$cockpit$cockpitPage$pt_BR cockpitPage = _Translations$cockpit$cockpitPage$pt_BR._(_root);
	@override late final _Translations$cockpit$welcomeView$pt_BR welcomeView = _Translations$cockpit$welcomeView$pt_BR._(_root);
	@override late final _Translations$cockpit$paneView$pt_BR paneView = _Translations$cockpit$paneView$pt_BR._(_root);
	@override late final _Translations$cockpit$fileTreePanel$pt_BR fileTreePanel = _Translations$cockpit$fileTreePanel$pt_BR._(_root);
	@override late final _Translations$cockpit$fileViewer$pt_BR fileViewer = _Translations$cockpit$fileViewer$pt_BR._(_root);
	@override late final _Translations$cockpit$workspaceSettingsDialog$pt_BR workspaceSettingsDialog = _Translations$cockpit$workspaceSettingsDialog$pt_BR._(_root);
	@override late final _Translations$cockpit$realmDialogs$pt_BR realmDialogs = _Translations$cockpit$realmDialogs$pt_BR._(_root);
	@override late final _Translations$cockpit$dbRedisTable$pt_BR dbRedisTable = _Translations$cockpit$dbRedisTable$pt_BR._(_root);
	@override late final _Translations$cockpit$dbQueryView$pt_BR dbQueryView = _Translations$cockpit$dbQueryView$pt_BR._(_root);
	@override late final _Translations$cockpit$httpView$pt_BR httpView = _Translations$cockpit$httpView$pt_BR._(_root);
	@override late final _Translations$cockpit$kanbanView$pt_BR kanbanView = _Translations$cockpit$kanbanView$pt_BR._(_root);
	@override late final _Translations$cockpit$dbPanel$pt_BR dbPanel = _Translations$cockpit$dbPanel$pt_BR._(_root);
	@override late final _Translations$cockpit$dbNeo4jView$pt_BR dbNeo4jView = _Translations$cockpit$dbNeo4jView$pt_BR._(_root);
	@override late final _Translations$cockpit$dbMongoView$pt_BR dbMongoView = _Translations$cockpit$dbMongoView$pt_BR._(_root);
	@override late final _Translations$cockpit$dbConnectionDialog$pt_BR dbConnectionDialog = _Translations$cockpit$dbConnectionDialog$pt_BR._(_root);
	@override late final _Translations$cockpit$sshPrompts$pt_BR sshPrompts = _Translations$cockpit$sshPrompts$pt_BR._(_root);
	@override late final _Translations$cockpit$projectsRail$pt_BR projectsRail = _Translations$cockpit$projectsRail$pt_BR._(_root);
	@override late final _Translations$cockpit$findBar$pt_BR findBar = _Translations$cockpit$findBar$pt_BR._(_root);
	@override late final _Translations$cockpit$contentSearch$pt_BR contentSearch = _Translations$cockpit$contentSearch$pt_BR._(_root);
	@override late final _Translations$cockpit$topbar$pt_BR topbar = _Translations$cockpit$topbar$pt_BR._(_root);
	@override late final _Translations$cockpit$tasks$pt_BR tasks = _Translations$cockpit$tasks$pt_BR._(_root);
	@override late final _Translations$cockpit$notifications$pt_BR notifications = _Translations$cockpit$notifications$pt_BR._(_root);
	@override late final _Translations$cockpit$terminalLink$pt_BR terminalLink = _Translations$cockpit$terminalLink$pt_BR._(_root);
	@override late final _Translations$cockpit$terminal$pt_BR terminal = _Translations$cockpit$terminal$pt_BR._(_root);
	@override late final _Translations$cockpit$remoteHost$pt_BR remoteHost = _Translations$cockpit$remoteHost$pt_BR._(_root);
	@override late final _Translations$cockpit$browserPane$pt_BR browserPane = _Translations$cockpit$browserPane$pt_BR._(_root);
	@override late final _Translations$cockpit$documentWindow$pt_BR documentWindow = _Translations$cockpit$documentWindow$pt_BR._(_root);
	@override late final _Translations$cockpit$gallery$pt_BR gallery = _Translations$cockpit$gallery$pt_BR._(_root);
	@override late final _Translations$cockpit$notebook$pt_BR notebook = _Translations$cockpit$notebook$pt_BR._(_root);
	@override late final _Translations$cockpit$layoutPreview$pt_BR layoutPreview = _Translations$cockpit$layoutPreview$pt_BR._(_root);
	@override late final _Translations$cockpit$telemetry$pt_BR telemetry = _Translations$cockpit$telemetry$pt_BR._(_root);
	@override late final _Translations$cockpit$panelView$pt_BR panelView = _Translations$cockpit$panelView$pt_BR._(_root);
	@override late final _Translations$cockpit$cloneRepoDialog$pt_BR cloneRepoDialog = _Translations$cockpit$cloneRepoDialog$pt_BR._(_root);
}

// Path: settings
class _Translations$settings$pt_BR extends Translations$settings$en {
	_Translations$settings$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override late final _Translations$settings$language$pt_BR language = _Translations$settings$language$pt_BR._(_root);
	@override late final _Translations$settings$page$pt_BR page = _Translations$settings$page$pt_BR._(_root);
	@override late final _Translations$settings$remoteHosts$pt_BR remoteHosts = _Translations$settings$remoteHosts$pt_BR._(_root);
}

// Path: automation
class _Translations$automation$pt_BR extends Translations$automation$en {
	_Translations$automation$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override late final _Translations$automation$error$pt_BR error = _Translations$automation$error$pt_BR._(_root);
}

// Path: fileOperation
class _Translations$fileOperation$pt_BR extends Translations$fileOperation$en {
	_Translations$fileOperation$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override late final _Translations$fileOperation$error$pt_BR error = _Translations$fileOperation$error$pt_BR._(_root);
}

// Path: graphSubagent
class _Translations$graphSubagent$pt_BR extends Translations$graphSubagent$en {
	_Translations$graphSubagent$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get badge => 'SUBAGENTE TEMPORÁRIO';
	@override String get nameFallback => 'Subagente';
	@override String get active => '● em execução';
	@override String get disconnected => '◌ host desconectado';
	@override String tooltip({required Object type, required Object id, required Object harness, required Object tab, required Object time}) => 'Subagente temporário: ${type}\nID: ${id}\nFerramenta: ${harness}\nControlado pela aba ${tab}\nIniciado: ${time}\nTokens/contexto: indisponíveis neste hook\nFonte: hook SubagentStart';
}

// Path: graphView
class _Translations$graphView$pt_BR extends Translations$graphView$en {
	_Translations$graphView$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get legend => 'LEGENDA';
	@override String get working => 'Trabalhando';
	@override String get waiting => 'Aguardando';
	@override String get idle => 'Ocioso';
	@override String get starting => 'Iniciando';
	@override String get ended => 'Encerrado';
	@override String get disconnected => 'Host desconectado';
	@override String get unknown => 'Desconhecido';
	@override String get planned => 'Vínculo planejado';
	@override String get observed => 'Troca observada';
	@override String get temporary => 'Subagente temporário';
	@override String get unresolvedPeer => 'Destinatário Claude';
	@override String get unresolvedPeerHint => 'Aba ainda não identificada';
	@override String unresolvedPeerTooltip({required Object address}) => 'Mensagem observada para ${address}. O Cockpit ainda não identificou uma aba correspondente; nenhuma conexão entre terminais foi presumida.';
	@override String get noRole => 'Função não definida';
	@override String get terminal => 'Terminal';
	@override String get defaultModel => 'Modelo padrão';
	@override String context({required Object percent}) => 'Contexto ${percent}%';
	@override String get contextUnavailable => 'Contexto indisponível';
	@override String get compactHint => 'Compactação sugerida';
	@override String get handoffHint => 'Prepare um handoff';
	@override String get connections => 'Conexões';
	@override String get noConnections => 'Sem conexões planejadas';
	@override String get openTerminal => 'Abrir terminal';
	@override String get controlledBy => 'Controlado pelo terminal principal';
	@override String tokens({required Object count}) => 'Tokens: ${count}';
	@override String get metrics => 'MÉTRICAS';
	@override String source({required Object value}) => 'Fonte: ${value}';
	@override String updated({required Object value}) => 'Atualizado: ${value}';
	@override String get tooltipSession => 'SESSÃO';
	@override String get tooltipContext => 'CONTEXTO E TOKENS';
	@override String get tooltipMachine => 'MÁQUINA';
	@override String tooltipIdentity({required Object tool, required Object model, required Object status}) => '${tool} · ${model} · ${status}';
	@override String tooltipUsage({required Object used, required Object window}) => '${used} / ${window} tokens de contexto';
	@override String tooltipCpu({required Object value}) => 'CPU ${value}%';
	@override String tooltipRam({required Object value}) => 'RAM ${value} MiB';
	@override String tooltipSourceUpdated({required Object source, required Object time}) => '${source} · ${time}';
	@override String tooltipReason({required Object reason}) => 'Indisponível: ${reason}';
}

// Path: theme
class _Translations$theme$pt_BR extends Translations$theme$en {
	_Translations$theme$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override late final _Translations$theme$error$pt_BR error = _Translations$theme$error$pt_BR._(_root);
}

// Path: workspaceView
class _Translations$workspaceView$pt_BR extends Translations$workspaceView$en {
	_Translations$workspaceView$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get terminals => 'Terminais';
	@override String get boxes => 'Lista';
	@override String get graph => 'Grafo';
	@override String get newTerminal => 'Novo terminal';
	@override String get configure => 'Configurar terminal';
	@override String get closeInspector => 'Fechar inspector';
	@override String get search => 'Buscar nome ou função';
	@override String get allStates => 'Todos os estados';
	@override String get name => 'Terminal';
	@override String get state => 'Estado';
	@override String get tool => 'Ferramenta';
	@override String get role => 'Função';
	@override String get context => 'Contexto';
	@override String get optionalRole => 'Função (opcional)';
	@override String get model => 'Modelo (vazio = padrão)';
	@override String get noTool => 'Nenhuma';
	@override String get shell => 'Shell';
	@override String get working => 'Trabalhando';
	@override String get waiting => 'Aguardando';
	@override String get idle => 'Ocioso';
	@override String get closed => 'Encerrado';
	@override String get disconnected => 'Desconectado';
	@override String get unavailable => 'Indisponível';
	@override String get noRole => 'Adicionar função';
	@override String get noBoxes => 'Nenhum terminal ainda';
	@override String get noMatches => 'Nenhum terminal corresponde à busca';
	@override String get selectBox => 'Selecione uma box para visualizar o terminal';
	@override String get noSession => 'Este terminal não tem sessão';
	@override String get startShell => 'Iniciar terminal';
	@override String get openTerminal => 'Abrir em Terminais';
	@override String get save => 'Salvar';
	@override String get saved => 'Configuração salva';
	@override String get startCli => 'Iniciar CLI';
	@override String get cliLaunchQueued => 'Na fila para iniciar';
	@override String get cliLaunchAlreadyQueued => 'Já há uma partida do CLI na fila para este terminal.';
	@override String get cliLaunchChanged => 'O terminal mudou antes da partida do CLI.';
	@override String get cliLaunchMemoryPressure => 'A memória do Windows está sob pressão. Tente iniciar o CLI quando houver memória disponível.';
	@override String get compact => 'Compactar contexto';
	@override String get handoff => 'Preparar handoff';
	@override String get handoffTitle => 'Resumo de handoff';
	@override String get handoffHelp => 'Descreva o estado atual e os próximos passos. O resumo será copiado para a nova sessão.';
	@override String get handoffReady => 'Nova sessão preparada. Cole o resumo copiado quando a ferramenta estiver pronta.';
	@override String get handoffSessionReady => 'Nova sessão preparada';
	@override String get handoffCopyUnavailable => 'A sessão foi criada, mas o resumo não foi copiado. Selecione e copie o resumo abaixo para continuar.';
	@override String get handoffSessionLabel => 'Sessão';
	@override String get connections => 'Conexões';
	@override String get noConnections => 'Sem conexões';
	@override String get cancel => 'Cancelar';
	@override String get error => 'Não foi possível atualizar a box';
	@override String get planned => 'Conexão planejada';
	@override String get observed => 'Atividade observada';
	@override String get temporary => 'Subagente temporário';
	@override String get linkBoxes => 'Ligar terminais';
	@override String get selectEndpoints => 'Selecione origem e destino';
	@override String get zoomFit => 'Redefinir zoom';
	@override String get session => 'Sessão';
	@override String get configuration => 'Configuração';
	@override String get nameRequired => 'Informe um nome para o terminal';
	@override String get removeLink => 'Remover conexão';
	@override String get handoffSummary => 'Resumo';
	@override String get copyRole => 'Copiar função';
	@override String get showInspector => 'Mostrar inspector';
	@override String get addConnection => 'Ligar a outro terminal';
	@override String get actions => 'Ações';
	@override String get closeTerminal => 'Ocultar terminal';
	@override String get legend => 'Legenda';
	@override String get portableHint => 'Salvo no arquivo .orc. Ações de sessão ficam no menu do terminal.';
}

// Path: terminalAttachment
class _Translations$terminalAttachment$pt_BR extends Translations$terminalAttachment$en {
	_Translations$terminalAttachment$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String importing({required Object completed, required Object total}) => 'Copiando anexos: ${completed}/${total}';
	@override String get nativeImage => 'Colagem da imagem solicitada ao agente.';
	@override String get referenced => 'Referências locais inseridas.';
	@override String get remoteUnavailable => 'Arquivos e imagens ainda não são aceitos em terminais remotos. Cole texto ou transfira o arquivo para o host.';
	@override String failed({required Object detail}) => 'Não foi possível inserir alguns anexos: ${detail}';
}

// Path: orchestration
class _Translations$orchestration$pt_BR extends Translations$orchestration$en {
	_Translations$orchestration$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get newTerminal => 'Novo terminal';
	@override String get reload => 'Recarregar';
	@override String get savePending => 'Alterações não salvas';
	@override String get removed => 'Uma definição foi removida do arquivo. Encerrar o terminal?';
	@override String get closeTerminal => 'Encerrar terminal';
	@override String get restoreDefinition => 'Manter terminal e restaurar definição';
	@override String get directory => 'Diretório relativo à worktree';
	@override String get openTerminal => 'Ir para terminal';
	@override String get importTitle => 'Importar configuração existente?';
	@override String get importHelp => 'Encontramos boxes do PR #269. Você pode incluir suas funções, ferramentas, ordem, posições e conexões no novo documento. Os terminais atuais serão incluídos em ambos os casos.';
	@override String get createWithoutImport => 'Criar sem importar';
	@override String get importLegacy => 'Importar configuração';
	@override String get noCli => 'Nenhuma CLI detectada';
	@override String get connectedCli => 'CLI conectada';
	@override String get needsInput => 'Precisa da sua atenção';
	@override String get newActivity => 'Novo resultado';
	@override String get roleMissing => 'Sem função definida. Consulte o agente conectado para sugerir uma função.';
	@override String get askRole => 'Consultar agente sobre a função';
	@override String get askingRole => 'Aguardando o agente…';
	@override String get roleSuggestion => 'Função sugerida — revise antes de salvar';
	@override String get useSuggestion => 'Usar sugestão';
	@override String get discardSuggestion => 'Descartar';
	@override String get roleNoAgent => 'Nenhuma CLI detectada neste terminal.';
	@override String get roleBusy => 'Aguarde o agente ficar ocioso para consultar.';
	@override String get roleChanged => 'O terminal ou documento mudou. Consulte novamente.';
	@override String get roleTimeout => 'O agente não retornou uma sugestão a tempo. Tente novamente ou preencha a função manualmente.';
	@override String get roleInvalid => 'O agente retornou uma sugestão de função inválida.';
	@override String get noBoxSelected => 'Selecione um terminal na lista ou no grafo para trabalhar nele.';
}

// Path: core.clipboard
class _Translations$core$clipboard$pt_BR extends Translations$core$clipboard$en {
	_Translations$core$clipboard$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get writeFailed => 'Não foi possível copiar para a área de transferência. Tente novamente.';
}

// Path: core.bootstrapError
class _Translations$core$bootstrapError$pt_BR extends Translations$core$bootstrapError$en {
	_Translations$core$bootstrapError$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Falha ao inicializar o Cockpit';
	@override String get retry => 'Tentar novamente';
}

// Path: core.macosNotifications
class _Translations$core$macosNotifications$pt_BR extends Translations$core$macosNotifications$en {
	_Translations$core$macosNotifications$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Ativar notificações no macOS';
	@override String get intro => 'As notificações estão desativadas nas configurações do sistema. Siga os passos abaixo para ativá-las:';
	@override String get step1 => 'Abra as Configurações do Sistema no seu Mac.';
	@override String get step2 => 'Acesse a seção Notificações na barra lateral esquerda.';
	@override String get step3 => 'Encontre e selecione o aplicativo Cockpit na lista.';
	@override String get step4 => 'Ative a opção Permitir Notificações.';
	@override String get tip => 'Dica: se o aplicativo não aparecer na lista, feche e reabra-o para acionar seu registro no sistema.';
	@override String get gotIt => 'Entendi';
}

// Path: core.appErrorView
class _Translations$core$appErrorView$pt_BR extends Translations$core$appErrorView$en {
	_Translations$core$appErrorView$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get renderFailed => 'Esta parte do aplicativo falhou ao renderizar';
	@override String get details => 'Detalhes';
	@override String get renderErrorTitle => 'Erro de renderização';
}

// Path: core.errorReportDialog
class _Translations$core$errorReportDialog$pt_BR extends Translations$core$errorReportDialog$en {
	_Translations$core$errorReportDialog$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get defaultDescription => 'Algo deu errado. Os detalhes abaixo foram salvos no log — você pode reportá-los para que isso seja corrigido.';
	@override String get copyDetails => 'Copiar detalhes';
	@override String get reportIssue => 'Reportar problema';
}

// Path: core.windowControls
class _Translations$core$windowControls$pt_BR extends Translations$core$windowControls$en {
	_Translations$core$windowControls$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get minimize => 'Minimizar';
	@override String get maximize => 'Maximizar';
	@override String get close => 'Fechar';
}

// Path: core.crash
class _Translations$core$crash$pt_BR extends Translations$core$crash$en {
	_Translations$core$crash$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Encerramento inesperado';
	@override String get bannerTitle => 'O Cockpit fechou inesperadamente';
	@override String get report => 'Reportar';
	@override String get dismiss => 'Dispensar';
	@override String crashMessage({required Object version}) => 'A sessão anterior (versão ${version}) terminou sem encerrar corretamente. Quer reportar? O log vai junto e você pode revisar tudo antes de enviar.';
	@override String crashError({required Object startedAt, required Object pid}) => 'A sessão iniciada em ${startedAt} (pid ${pid}) terminou sem encerramento limpo.';
	@override String get crashDescription => 'Nenhum erro foi capturado: o app foi encerrado pelo sistema. O log abaixo é dessa sessão e é a parte mais útil.';
}

// Path: core.menu
class _Translations$core$menu$pt_BR extends Translations$core$menu$en {
	_Translations$core$menu$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get settings => 'Configurações…';
	@override String get checkForUpdates => 'Verificar Atualizações…';
	@override String get file => 'Arquivo';
	@override String get newTerminal => 'Novo Terminal';
	@override String get newFile => 'Novo Arquivo';
	@override String get openWorkspace => 'Abrir Workspace';
	@override String get goToFile => 'Ir para Arquivo…';
	@override String get save => 'Salvar';
	@override String get discard => 'Descartar';
	@override String get format => 'Formatar';
	@override String get view => 'Exibir';
	@override String get toggleWorkspacePanel => 'Alternar Painel de Workspaces';
	@override String get toggleFiles => 'Alternar Arquivos';
	@override String get splitRight => 'Dividir à Direita';
	@override String get splitDown => 'Dividir Abaixo';
	@override String get focusPane => 'Focar Painel';
	@override String get focusLeft => 'Esquerda  (⌘⌥←)';
	@override String get focusRight => 'Direita  (⌘⌥→)';
	@override String get focusUp => 'Acima  (⌘⌥↑)';
	@override String get focusDown => 'Abaixo  (⌘⌥↓)';
	@override String get selectTab => 'Selecionar Aba';
	@override String tabN({required Object n}) => 'Aba ${n}';
	@override String get lastTab => 'Última Aba';
	@override String get previousWorkspace => 'Workspace Anterior';
	@override String get nextWorkspace => 'Próximo Workspace';
	@override String get toggleWordWrap => 'Alternar Quebra de Linha';
	@override String get zoomIn => 'Aumentar Zoom';
	@override String get zoomOut => 'Diminuir Zoom';
	@override String get actualSize => 'Tamanho Real';
	@override String get window => 'Janela';
	@override String get quit => 'Sair';
	@override String get minimize => 'Minimizar';
	@override String get zoom => 'Zoom';
}

// Path: cockpit.confirmDialog
class _Translations$cockpit$confirmDialog$pt_BR extends Translations$cockpit$confirmDialog$en {
	_Translations$cockpit$confirmDialog$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get unsavedChangesTitle => 'Alterações não salvas';
	@override String unsavedChangesMessage({required Object fileName}) => '“${fileName}” tem alterações não salvas. Salvar antes de fechar?';
	@override String get dontSave => 'Não salvar';
	@override String get saveAndClose => 'Salvar e fechar';
}

// Path: cockpit.neovim
class _Translations$cockpit$neovim$pt_BR extends Translations$cockpit$neovim$en {
	_Translations$cockpit$neovim$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get unavailable => 'O Neovim não está disponível. Abrindo no Cockpit.';
	@override String get openFailed => 'Não foi possível acessar o Neovim. Abrindo no Cockpit.';
	@override String get unsavedTitle => 'Buffers não salvos no Neovim';
	@override String get unsavedMessage => 'O Neovim tem buffers modificados. Fechar a aba e descartar essas alterações?';
	@override String get closeAnyway => 'Fechar mesmo assim';
}

// Path: cockpit.worktreeCreateDialog
class _Translations$cockpit$worktreeCreateDialog$pt_BR extends Translations$cockpit$worktreeCreateDialog$en {
	_Translations$cockpit$worktreeCreateDialog$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get forkTitle => 'Fork da worktree';
	@override String get createTitle => 'Criar worktree';
	@override String forkSubtitle({required Object root}) => 'Nova worktree ramificada a partir de ${root}.';
	@override String createSubtitle({required Object root}) => 'Nova feature em ${root} — novo branch a partir do HEAD atual.';
	@override String get namePlaceholder => 'feat/minha-feature';
	@override String get errorWhitespace => 'Sem espaços no nome.';
	@override String get errorInvalidChar => 'Caractere inválido para nome de branch.';
	@override String get errorInvalidSequence => 'Sequência inválida (ex.: "..", "//", começar/terminar com "/").';
	@override String get errorReserved => 'Posição reservada (não comece com "-"/"." nem termine com ".lock").';
	@override String get errorDuplicateBranch => 'Já existe um branch com esse nome.';
	@override String get errorDuplicateWorktree => 'Já existe uma worktree com esse nome.';
	@override String errorBranchHierarchyConflict({required Object target, required Object existing}) => 'Não é possível criar o branch \'${target}\' porque ele conflita com o branch \'${existing}\' já existente.';
	@override String get errorBranchHierarchicalConflictGeneral => 'Já existe um branch com uma hierarquia conflitante.';
	@override String get fork => 'Fork';
	@override String get postCheckoutHint => 'Este repositório tem um hook post-checkout.';
	@override String get running => 'Executando…';
	@override String get advancedSettings => 'Configurações Avançadas';
	@override String get copyIgnored => 'Copiar arquivos ignorados (.gitignore)';
	@override String get copyIgnoredDesc => 'Copia arquivos ignorados pelo .gitignore (ex: .env, chaves locais) para a nova pasta.';
	@override String get copyUntracked => 'Copiar arquivos não rastreados';
	@override String get copyUntrackedDesc => 'Copia arquivos novos ou modificados que ainda não foram adicionados ao stage.';
	@override String get baseBranch => 'Branch base';
	@override String get baseBranchDesc => 'O branch de onde a nova worktree e branch serão ramificados.';
	@override String get fetchRemote => 'Sincronizar branch remota (fetch)';
	@override String get fetchRemoteDesc => 'Roda git fetch para garantir que a branch base esteja confirmada antes de criar a worktree.';
	@override String get searchBranch => 'Buscar branch...';
	@override String get back => 'Voltar';
}

// Path: cockpit.branchSwitchDialog
class _Translations$cockpit$branchSwitchDialog$pt_BR extends Translations$cockpit$branchSwitchDialog$en {
	_Translations$cockpit$branchSwitchDialog$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String title({required Object label}) => 'Trocar branch — ${label}';
	@override String subtitle({required Object current}) => 'Branch atual: ${current}';
	@override String get search => 'Buscar branches...';
	@override String get local => 'Branches locais';
	@override String get remote => 'Branches remotas';
	@override String get switchAction => 'Trocar';
	@override String get empty => 'Nenhuma branch encontrada.';
	@override String get current => 'atual';
}

// Path: cockpit.commitMessageDialog
class _Translations$cockpit$commitMessageDialog$pt_BR extends Translations$cockpit$commitMessageDialog$en {
	_Translations$cockpit$commitMessageDialog$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get commitTitle => 'Commit';
	@override String get stageAndCommitTitle => 'Stage e Commit';
	@override String scopeNote({required Object fileName}) => 'Commit apenas de "${fileName}".';
	@override String get placeholder => 'fix: resumo curto da mudança';
	@override String get errorEmptySubject => 'A primeira linha (assunto) não pode ficar vazia.';
	@override String errorTooShort({required Object min}) => 'Assunto muito curto (mín. ${min} caracteres).';
	@override String errorTooLong({required Object max}) => 'Assunto muito longo (máx. ${max} caracteres).';
	@override String get errorTrailingPeriod => 'O assunto não deve terminar com ponto.';
	@override String get errorControlChars => 'O assunto contém caracteres de controle.';
	@override String get errorBlankSecondLine => 'Deixe a segunda linha em branco (separador entre assunto e corpo do git).';
	@override String get generate => 'Gerar mensagem de commit';
	@override String generateWith({required Object harness}) => 'Gerar com ${harness}';
	@override String get generating => 'Gerando…';
	@override String get cancelGeneration => 'Cancelar geração';
}

// Path: cockpit.tasksPanel
class _Translations$cockpit$tasksPanel$pt_BR extends Translations$cockpit$tasksPanel$en {
	_Translations$cockpit$tasksPanel$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get reloadTasksTooltip => 'Recarregar tasks';
	@override String get restartTooltip => 'Reiniciar';
	@override String get stopTooltip => 'Parar';
	@override String get runTooltip => 'Executar';
	@override String sendsKeyTooltip({required Object label, required Object key}) => '${label} (envia \'${key}\')';
	@override String get startingTooltip => 'Iniciando…';
	@override String get stoppingTooltip => 'Parando…';
	@override String get switchProfileTooltip => 'Trocar perfil';
	@override String get moreKeysTooltip => 'Mais teclas';
	@override String get sectionTasks => 'TAREFAS';
	@override String get noTasks => 'Nenhuma tarefa detectada neste projeto.';
	@override String get createTasksJson => 'Criar tasks.json';
	@override String get importWorkspaceTasks => 'Importar do workspace';
	@override String get importingTasks => 'Importando tasks…';
	@override String get importSourceMissing => 'O workspace de origem não possui um arquivo de tasks.';
	@override String get importFailed => 'Não foi possível importar as tasks. Tente novamente.';
	@override String get copy => 'Copiar';
	@override String get copyAll => 'Copiar tudo';
	@override String get clearConsole => 'Limpar console';
	@override String get generateComposeTasks => 'Gerar tasks do Compose';
	@override String get selectComposeEngine => 'Escolha uma engine Compose';
	@override String get noComposeEngine => 'Docker Compose ou Podman Compose não foi encontrado.';
	@override String get invalidComposeFile => 'O arquivo ativo não é um Compose válido com services.';
	@override String get invalidTasksJson => 'tasks.json é inválido. Nenhuma alteração foi gravada.';
	@override String composeConflicts({required Object labels}) => 'Tasks não Compose com rótulos conflitantes foram mantidas: ${labels}';
	@override String deviceTooltip({required Object name}) => 'Executar em ${name}';
	@override String deviceUnavailableTooltip({required Object name}) => '${name} não está disponível';
	@override String get noDevicesTooltip => 'Nenhum dispositivo compatível';
	@override String get noDevicesMenu => 'Nenhum dispositivo compatível';
	@override String get lookingForDevices => 'Procurando dispositivos…';
	@override String get deviceDiscoveryFailed => 'Não foi possível listar os dispositivos. A execução continua disponível; abra este menu para tentar novamente.';
	@override String get openDevTools => 'Abrir DevTools';
}

// Path: cockpit.cockpitPage
class _Translations$cockpit$cockpitPage$pt_BR extends Translations$cockpit$cockpitPage$en {
	_Translations$cockpit$cockpitPage$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get chooseProjectFolderDialogTitle => 'Escolha a pasta do projeto';
	@override String get chooseWorkspaceFolderDialogTitle => 'Escolha a pasta do workspace';
	@override String get workspaceRenamedTitle => 'Workspace renomeado';
	@override String workspaceRenamedMessage({required Object name}) => 'O novo nome "${name}" só será enviado aos agentes após reiniciar o workspace ou o aplicativo.';
	@override String syncTitle({required Object label}) => 'Sync — ${label}';
	@override String pullTitle({required Object label}) => 'Pull — ${label}';
	@override String pushTitle({required Object label}) => 'Push — ${label}';
	@override String switchBranchTitle({required Object label}) => 'Trocar branch — ${label}';
	@override String updateFromParentTitle({required Object name}) => 'Atualizar a partir do Pai — ${name}';
	@override String mergeToParentTitle({required Object name}) => 'Merge para o Pai — ${name}';
	@override String get worktreeMergedAndRemoved => 'Worktree mesclada e removida.';
	@override String get nothingWasChanged => 'Nada foi alterado.';
	@override String get newRealmTitle => 'Novo realm';
	@override String get closeWorkspaceTitle => 'Fechar workspace';
	@override String closeWorkspaceMessage({required Object name}) => 'Fechar "${name}"? Os agentes deste workspace serão encerrados. A pasta no disco é mantida.';
	@override String get closeAction => 'Fechar';
	@override String get removeWorktreeTitle => 'Remover worktree';
	@override String removeWorktreeMessage({required Object name, required Object warn}) => 'Remover "${name}"? A pasta da worktree e o branch serão excluídos e os agentes deste fork serão encerrados.${warn}';
	@override String removeWorktreeWarning({required Object name}) => '\n\nAviso: o branch "${name}" ainda não foi mesclado — removê-lo (git branch -D) descarta o trabalho não mesclado.';
	@override String get failedToRemoveWorktreeTitle => 'Falha ao remover a worktree';
	@override String get openLayoutTitle => 'Abrir layout';
	@override String get replaceLayoutTitle => 'Substituir o layout atual?';
	@override String replaceLayoutMessage({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 aba será fechada, e ela tem um processo em execução.',
		other: '${n} abas serão fechadas, inclusive as com processos em execução.',
	);
	@override String get replaceLayoutConfirm => 'Substituir';
	@override String get restartServerTooltip => 'Reiniciar servidor';
	@override String get noLspAvailable => 'Nenhum LSP disponível';
	@override String get lspRunning => 'em execução';
	@override String get lspStopped => 'parado';
}

// Path: cockpit.welcomeView
class _Translations$cockpit$welcomeView$pt_BR extends Translations$cockpit$welcomeView$en {
	_Translations$cockpit$welcomeView$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Bem-vindo ao Cockpit';
	@override String get subtitle => 'Abra uma pasta ou conecte a um host remoto para começar.';
	@override String get createWorkspace => 'Criar workspace';
	@override String get openLocalFolder => 'Abrir pasta local';
	@override String get connectHost => 'Conectar a um host';
	@override String get configureHost => 'Configurar host';
	@override String get addWorkspace => 'Adicionar workspace';
}

// Path: cockpit.paneView
class _Translations$cockpit$paneView$pt_BR extends Translations$cockpit$paneView$en {
	_Translations$cockpit$paneView$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get closePaneTitle => 'Fechar painel?';
	@override String closePaneMessage({required Object count}) => 'Isso fecha todas as ${count} aba(s) deste painel e encerra os agentes/terminais nele.';
	@override String get close => 'Fechar';
	@override String get closeOtherTabs => 'Fechar as outras';
	@override String get closeTabsToTheRight => 'Fechar à direita';
	@override String get closeAllTabs => 'Fechar todas';
	@override String get closeTabsTitle => 'Fechar abas?';
	@override String closeTabsMessage({required Object count}) => 'Isso fecha ${count} aba(s) e encerra os agentes/terminais nelas.';
	@override String get allTabs => 'Todas as abas';
	@override String get pinTab => 'Fixar aba';
	@override String get openInNewWindow => 'Abrir em nova janela';
	@override String get rename => 'Renomear';
	@override String get openAsMarkdown => 'Abrir como markdown';
	@override String get editInNeovim => 'Editar com Neovim';
	@override String get openAsBoard => 'Abrir como quadro';
	@override String get resetTitle => 'Redefinir título';
	@override String get copyId => 'Copiar Id';
	@override String get restartTab => 'Reiniciar';
	@override String get newTab => 'Nova aba';
	@override String get newTerminal => 'Novo terminal…';
	@override String get splitRight => 'Dividir à direita';
	@override String get splitDown => 'Dividir abaixo';
	@override String get closePane => 'Fechar painel';
	@override String get dropHereToMove => 'Solte aqui para mover a aba';
	@override String get dockAsTab => 'Encaixar como aba';
	@override String get openBrowser => 'Abrir navegador';
	@override String get openTerminal => 'Abrir terminal';
	@override String get openAsLayout => 'Abrir como layout';
	@override String get openAsYaml => 'Abrir como YAML';
	@override String get openAsPanel => 'Abrir como painel';
	@override String get openAsHtml => 'Abrir como HTML';
	@override String get openAsJson => 'Abrir como JSON';
	@override String get openAsOrchestration => 'Abrir como orquestração';
}

// Path: cockpit.fileTreePanel
class _Translations$cockpit$fileTreePanel$pt_BR extends Translations$cockpit$fileTreePanel$en {
	_Translations$cockpit$fileTreePanel$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get viewDiff => 'Ver Diff';
	@override String get commit => 'Commit';
	@override String get stageAndCommit => 'Stage e Commit';
	@override String get unstage => 'Tirar do stage';
	@override String get stageChanges => 'Colocar no stage';
	@override String get discardChanges => 'Descartar alterações';
	@override String get enterCommitMessage => 'Digite uma mensagem de commit.';
	@override String get commitUnavailable => 'Commit indisponível para este workspace.';
	@override String get gitErrorTitle => 'Erro do Git';
	@override String get deleteNewFileTitle => 'Excluir arquivo novo?';
	@override String get discardChangesTitle => 'Descartar alterações?';
	@override String deleteNewFileMessage({required Object name}) => '"${name}" é um arquivo novo e não pode ser restaurado. Excluir?';
	@override String discardOneMessage({required Object name}) => 'Descartar todas as alterações em "${name}"? Arquivos excluídos serão restaurados.';
	@override String get discard => 'Descartar';
	@override String get deleteAllNewFilesTitle => 'Excluir todos os arquivos novos?';
	@override String allNewFilesMessage({required Object count}) => 'Todos os ${count} arquivos são novos e serão excluídos. Isso não pode ser desfeito.';
	@override String discardTrackedMessage({required Object count, required Object extra}) => 'Descartar alterações em ${count} arquivo(s) rastreado(s)?${extra}';
	@override String discardTrackedExtra({required Object count}) => ' ${count} arquivo(s) novo(s) será(ão) mantido(s).';
	@override String get deleteAll => 'Excluir tudo';
	@override String get deleteQuestionTitle => 'Excluir?';
	@override String moveToTrash({required Object name}) => 'Mover “${name}” para a Lixeira?';
	@override String permanentlyDelete({required Object name}) => 'Excluir “${name}” permanentemente? Isso não pode ser desfeito.';
	@override String get couldNotDeleteTitle => 'Não foi possível excluir';
	@override String get moveQuestionTitle => 'Mover?';
	@override String moveMessage({required Object name, required Object dest}) => 'Mover “${name}” para “${dest}”?';
	@override String get moveAction => 'Mover';
	@override String get couldNotMoveTitle => 'Não foi possível mover';
	@override String get couldNotPasteTitle => 'Não foi possível colar';
	@override String get filesTooltip => 'Arquivos';
	@override String get searchTooltip => 'Buscar';
	@override String get sourceControlTooltip => 'Controle de versão';
	@override String get databaseTooltip => 'Banco de dados';
	@override String get sectionFiles => 'ARQUIVOS';
	@override String get newFile => 'Novo arquivo';
	@override String get newFolder => 'Nova pasta';
	@override String get refreshTooltip => 'Atualizar';
	@override String get collapseAll => 'Recolher todas as pastas';
	@override String get sectionSourceControl => 'CONTROLE DE VERSÃO';
	@override String get viewAsList => 'Ver como lista';
	@override String get viewAsTree => 'Ver como árvore';
	@override String get noFolderMessage => 'Nenhuma pasta — abra um workspace.';
	@override String get amend => 'Amend';
	@override String get commitMessagePlaceholder => 'Mensagem do commit';
	@override String get amendCommit => 'Amend do commit';
	@override String get lastCommit => 'último commit';
	@override String get openInFinder => 'Abrir no Finder';
	@override String get openInExplorer => 'Abrir no Explorer';
	@override String get openInFileManager => 'Abrir no gerenciador de arquivos';
	@override String get open => 'Abrir';
	@override String get openWith => 'Aplicativo padrão';
	@override String get openInNewWindow => 'Nova janela';
	@override String get openLayout => 'Layout';
	@override String get showGitDiff => 'Mostrar diff do git';
	@override String get createTerminal => 'Terminal';
	@override String get rename => 'Renomear';
	@override String get copy => 'Copiar';
	@override String get cut => 'Recortar';
	@override String get paste => 'Colar';
	@override String get copyRelativePath => 'Copiar caminho relativo';
	@override String get copyAbsolutePath => 'Copiar caminho absoluto';
	@override String get renameFailed => 'Falha ao renomear.';
	@override String get noChanges => 'Nenhuma alteração.';
	@override String stagedChangesHeader({required Object count}) => 'ALTERAÇÕES EM STAGE (${count})';
	@override String changesHeader({required Object count}) => 'ALTERAÇÕES (${count})';
	@override String get discardAllChanges => 'Descartar todas as alterações';
	@override String get unstageAllChanges => 'Tirar tudo do stage';
	@override String get stageAllChanges => 'Colocar tudo no stage';
	@override String get discardFolderChanges => 'Descartar alterações da pasta';
	@override String get unstageFolderChanges => 'Tirar pasta do stage';
	@override String get stageFolderChanges => 'Colocar pasta no stage';
	@override String get generateCommitMessage => 'Gerar mensagem de commit';
	@override String generateWith({required Object harness}) => 'Gerar com ${harness}';
	@override String get generateUnavailableWhileAmending => 'Indisponível durante o amend de um commit';
	@override String get cancelGeneration => 'Cancelar geração';
	@override String get changes => 'Alteracoes';
	@override String get history => 'Historico';
	@override String get historyRepository => 'Repositorio';
	@override String get historyNoRepository => 'Nenhum repositorio Git disponivel.';
	@override String get historyEmpty => 'Nenhum commit encontrado.';
	@override String get historyLoadFailed => 'Nao foi possivel carregar o historico Git.';
	@override String get historyUntitledCommit => 'Commit sem titulo';
	@override String get historyNow => 'agora';
	@override String historyMinutesAgo({required Object count}) => 'ha ${count} min';
	@override String historyHoursAgo({required Object count}) => 'ha ${count} h';
	@override String get historyYesterday => 'ontem';
	@override String get historyDayAgo => 'ha 1 dia';
	@override String historyDaysAgo({required Object count}) => 'ha ${count} dias';
	@override String get historyFiles => 'Arquivos alterados';
	@override String get historyFilesEmpty => 'Nenhum arquivo alterado.';
	@override String get historyFilesLoadFailed => 'Nao foi possivel carregar os arquivos alterados.';
	@override String get diffEmptyTree => 'Arvore vazia';
	@override String diffOriginal({required Object ref}) => 'Original ${ref}';
	@override String diffModified({required Object ref}) => 'Modificado ${ref}';
	@override String get diffWorkingTree => 'Diretorio de trabalho';
	@override String get diffBinaryFile => 'Arquivo binario - sem diff de texto.';
	@override String get diffNoChanges => 'Sem alteracoes.';
	@override String get diffSideBySide => 'Lado a lado';
	@override String get diffInline => 'Inline';
	@override String get diffModifiedContent => 'Conteúdo modificado';
	@override String get diffDeletedContent => 'O arquivo modificado está vazio porque foi removido.';
	@override String diffError({required Object detail}) => 'Não foi possível ler o diff: ${detail}';
	@override String get galleryTooltip => 'Galeria';
	@override String get sectionGallery => 'GALERIA';
	@override String get importQuestionTitle => 'Copiar aqui?';
	@override String importMessage({required Object count, required Object dest}) => 'Copiar ${count} itens para “${dest}”?';
	@override String get importAction => 'Copiar';
	@override String get couldNotImportTitle => 'Não foi possível copiar';
	@override String get fileManager => 'Gerenciador de arquivos';
	@override String get solutionTooltip => 'Solução';
	@override String get explorerTooltip => 'Explorer';
	@override String get switchSolution => 'Trocar solução';
	@override String get loadingSolution => 'Carregando solução…';
	@override String get solutionLoadFailed => 'Não foi possível ler a solução.';
	@override String projectCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 projeto',
		other: '${n} projetos',
	);
}

// Path: cockpit.fileViewer
class _Translations$cockpit$fileViewer$pt_BR extends Translations$cockpit$fileViewer$en {
	_Translations$cockpit$fileViewer$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get saveAs => 'Salvar como';
	@override String get couldNotSave => 'Não foi possível salvar';
	@override String get untitledDefaultName => 'sem-titulo.txt';
	@override String get cantOpen => 'Não é possível abrir este arquivo.';
	@override String get couldNotLoadImage => 'Não foi possível carregar a imagem.';
	@override String get preview => 'Pré-visualização';
	@override String get source => 'Código-fonte';
	@override String get reload => 'Recarregar';
	@override String get mermaidError => 'Erro no diagrama';
}

// Path: cockpit.workspaceSettingsDialog
class _Translations$cockpit$workspaceSettingsDialog$pt_BR extends Translations$cockpit$workspaceSettingsDialog$en {
	_Translations$cockpit$workspaceSettingsDialog$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get choosePhotoTitle => 'Escolher foto do workspace';
	@override String get title => 'Configurações do workspace';
	@override String get namePlaceholder => 'Nome do workspace';
	@override String get addPhoto => 'Adicionar foto';
	@override String get changePhoto => 'Alterar foto';
	@override String get remove => 'Remover';
	@override String get color => 'Cor';
	@override String get host => 'Host';
	@override String get folder => 'Pasta';
}

// Path: cockpit.realmDialogs
class _Translations$cockpit$realmDialogs$pt_BR extends Translations$cockpit$realmDialogs$en {
	_Translations$cockpit$realmDialogs$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get namePlaceholder => 'Nome do realm';
	@override String get duplicateName => 'Já existe um realm com esse nome.';
	@override String get newRealmTitle => 'Novo realm';
	@override String get renameRealmTitle => 'Renomear realm';
	@override String get rename => 'Renomear';
	@override String get deleteRealmTitle => 'Excluir realm';
	@override String deleteMessage({required Object name, required Object suffix}) => 'Excluir "${name}"? Nenhum workspace é excluído — só a lista de pastas muda.${suffix}';
	@override String get deleteSuffixOne => ' O workspace dele irá para o Padrão.';
	@override String deleteSuffixMany({required Object count}) => ' Os ${count} workspaces dele irão para o Padrão.';
	@override String get manageRealmsTitle => 'Gerenciar realms';
	@override String workspaceCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 workspace',
		other: '${n} workspaces',
	);
}

// Path: cockpit.dbRedisTable
class _Translations$cockpit$dbRedisTable$pt_BR extends Translations$cockpit$dbRedisTable$en {
	_Translations$cockpit$dbRedisTable$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get deleteKeyTitle => 'Excluir chave';
	@override String deleteKeyMessage({required Object key}) => 'Excluir "${key}" deste banco Redis?';
	@override String get refresh => 'Atualizar';
	@override String get newKey => 'Nova chave';
	@override String get columnKey => 'CHAVE';
	@override String get columnValue => 'VALOR';
	@override String get columnType => 'TIPO';
	@override String get columnTtl => 'TTL';
	@override String keyCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 chave',
		other: '${n} chaves',
	);
	@override String get noKeys => 'Nenhuma chave neste banco de dados.';
	@override String noKeysMatch({required Object pattern}) => 'Nenhuma chave corresponde a "${pattern}".';
	@override String get loadMore => 'Carregar mais';
	@override String get loadingFullValue => 'Carregando valor completo…';
	@override String get ttlMustBeNumber => 'TTL deve ser um número de segundos.';
	@override String get addKey => 'Adicionar chave';
	@override String get keyFieldHint => 'chave';
	@override String get ttlFieldHint => 'ttl (s, opcional)';
	@override String get valueFieldHint => 'valor';
	@override String get searchHint => 'Buscar — padrão, ex.: user:*';
}

// Path: cockpit.dbQueryView
class _Translations$cockpit$dbQueryView$pt_BR extends Translations$cockpit$dbQueryView$en {
	_Translations$cockpit$dbQueryView$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get saveQueryAs => 'Salvar query como';
	@override String get couldNotSave => 'Não foi possível salvar';
	@override String get selectDatabase => 'Selecionar banco de dados';
	@override String get noSqlConnections => 'Nenhuma conexão SQL';
	@override String get running => 'Executando…';
	@override String get runSelection => 'Executar seleção';
	@override String get run => 'Executar';
	@override String get pickDatabaseHint => 'Escolha um banco de dados acima e depois Executar (⌘↵).';
	@override String get runQueryHint => 'Execute a query (⌘↵) para ver os resultados aqui.';
	@override String get noRows => 'Nenhuma linha.';
	@override String rowsAffected({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 linha afetada',
		other: '${n} linhas afetadas',
	);
	@override String rowsFooter({required Object n}) => '${n} linhas';
	@override String get truncatedSuffix => ' · truncado (aumente -- limit)';
	@override String get table => 'Tabela';
	@override String get json => 'JSON';
	@override String get unsaved => 'não salvo';
	@override String get saved => 'salvo';
	@override String get copied => 'Copiado';
	@override String get copy => 'Copiar';
}

// Path: cockpit.httpView
class _Translations$cockpit$httpView$pt_BR extends Translations$cockpit$httpView$en {
	_Translations$cockpit$httpView$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get copyCurl => 'Copiar como cURL';
	@override String get saveRequestAs => 'Salvar request como';
	@override String get couldNotSave => 'Não foi possível salvar';
	@override String get run => 'Executar';
	@override String get runAll => 'Executar todos';
	@override String get expandToEdit => 'Expandir para editar';
	@override String get noMatchingVariables => 'Nenhuma variável encontrada';
	@override String get noScriptSuggestions => 'Nenhuma sugestão para esta expressão';
	@override String get running => 'Executando…';
	@override String get noEnvironment => 'No Environment';
	@override String get overrideTemporary => 'Temporária';
	@override String get overrideFile => 'Arquivo HTTP';
	@override String get overrideEnvironment => 'Ambiente';
	@override String get overrideGlobal => 'Global';
	@override String get overrideRestore => 'Restaurar';
	@override String get overrideApply => 'Aplicar';
	@override String get overrideInvalidNumber => 'Número inválido';
	@override String get overrideNonFiniteNumber => 'Informe um número finito';
	@override String get overrideInvalidBoolean => 'Use true ou false';
	@override String get overrideInvalidJson => 'JSON inválido';
	@override String unresolvedVariableNoEnvironment({required Object name}) => 'Nenhum ambiente selecionado. Não foi possível resolver a variável \'${name}\'.';
	@override String unresolvedVariableInEnvironment({required Object name, required Object environment}) => 'A variável \'${name}\' não está definida no ambiente \'${environment}\'.';
	@override String get noRequests => 'Nenhum request neste arquivo — escreva um, ex.: GET https://example.com';
	@override String get selectRequest => 'Selecionar request';
	@override String requestCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 request',
		other: '${n} requests',
	);
	@override String get runHint => 'Execute este request para ver a resposta aqui.';
	@override String get emptyBody => 'Corpo da resposta vazio.';
	@override String get response => 'Resposta';
	@override String get copyResponse => 'Copiar conteúdo';
	@override String get saveResponse => 'Salvar resposta';
	@override String get clearResponse => 'Limpar resposta';
	@override String get body => 'JSON';
	@override String get headers => 'Headers';
	@override String get raw => 'Text';
	@override String get tests => 'Testes';
	@override String get script => 'Script';
	@override String get noTests => 'Nenhum teste registrado.';
	@override String get noScriptOutput => 'Nenhuma saída do script.';
	@override String get truncatedSuffix => ' · truncado (resposta grande demais)';
	@override late final _Translations$cockpit$httpView$error$pt_BR error = _Translations$cockpit$httpView$error$pt_BR._(_root);
}

// Path: cockpit.kanbanView
class _Translations$cockpit$kanbanView$pt_BR extends Translations$cockpit$kanbanView$en {
	_Translations$cockpit$kanbanView$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get filter => 'Filtrar';
	@override String get filterTitlePlaceholder => 'Buscar por título';
	@override String get filterLabels => 'Marcadores';
	@override String get filterClear => 'Limpar';
	@override String get filterDependencies => 'Dependências';
	@override String get filterBlocked => 'Bloqueado';
	@override String get filterReady => 'Pronto';
	@override String get blockedBy => 'Bloqueado por';
	@override String get addBlocker => 'Adicionar card bloqueador';
	@override String get searchCards => 'Buscar cards';
	@override String get unknownCard => 'desconhecido';
	@override String get boardView => 'Quadro';
	@override String get listView => 'Lista';
	@override String get refresh => 'Atualizar do disco';
	@override String get manageLabels => 'Marcadores';
	@override String get labelsTitle => 'Marcadores deste quadro';
	@override String get labelNamePlaceholder => 'nome do marcador';
	@override String labelUsage({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 card',
		other: '${n} cards',
	);
	@override String get deleteLabel => 'Apagar marcador';
	@override String get newCard => 'novo card';
	@override String get newCardTitle => 'Novo card';
	@override String get newColumn => 'Nova coluna';
	@override String get columnNameTitle => 'Nome da coluna';
	@override String get dragColumn => 'Arrastar coluna';
	@override String get columnOptions => 'Opções da coluna';
	@override String get renameColumn => 'Renomear coluna';
	@override String get moveColumnLeft => 'Mover pra esquerda';
	@override String get moveColumnRight => 'Mover pra direita';
	@override String get deleteColumn => 'Apagar coluna';
	@override String get newCardHere => 'Novo card aqui';
	@override String get duplicateCard => 'Duplicar';
	@override String get cardLabels => 'Marcadores';
	@override String get deleteCard => 'Apagar card';
	@override String get advance => 'Passar pra próxima coluna';
	@override String get advanceHold => 'Mover para a próxima coluna (segurar: mover para a última)';
	@override String get advanceBack => 'Voltar uma coluna';
	@override String get emptyColumn => 'Sem cards';
	@override String cardCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 card',
		other: '${n} cards',
	);
	@override String get notes => 'Nota';
	@override String get notesPlaceholder => 'Escreva uma nota';
	@override String get comments => 'Comentários';
	@override String get addComment => 'Adicionar comentário';
	@override String get commentPlaceholder => 'Escreva um comentário';
	@override String get noComments => 'Nenhum comentário ainda';
	@override String get closeDetail => 'Fechar';
	@override String get notABoard => 'Este arquivo ainda não tem colunas ## — ele abre como markdown.';
	@override String get startBoard => 'Começar um quadro';
	@override String get couldNotSave => 'Não deu pra salvar o quadro';
	@override String get unrecognizedBlock => 'Não reconhecido pelo parser — arrasta inteiro, sem edição inline.';
	@override late final _Translations$cockpit$kanbanView$deleteColumnDialog$pt_BR deleteColumnDialog = _Translations$cockpit$kanbanView$deleteColumnDialog$pt_BR._(_root);
}

// Path: cockpit.dbPanel
class _Translations$cockpit$dbPanel$pt_BR extends Translations$cockpit$dbPanel$en {
	_Translations$cockpit$dbPanel$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get sectionDatabase => 'BANCO DE DADOS';
	@override String get edit => 'Editar…';
	@override String get copyName => 'Copiar nome';
	@override String get newQuery => 'Nova query';
	@override String get browseKeys => 'Ver chaves';
	@override String get openCypher => 'Abrir consulta Cypher';
	@override String get neo4jLabels => 'Labels';
	@override String get neo4jRelationshipTypes => 'Tipos de relacionamento';
	@override String get neo4jNoLabels => 'Nenhum label.';
	@override String get neo4jNoRelationshipTypes => 'Nenhum tipo de relacionamento.';
	@override String get neo4jLoading => 'Carregando…';
	@override String get deleteConnectionTitle => 'Excluir conexão';
	@override String deleteConnectionMessage({required Object name}) => 'Remover "${name}" deste workspace? Qualquer senha salva será descartada. Arquivos .dbq que fazem referência a ela não são afetados.';
	@override String footer({required Object n}) => '.cockpit/databases.json · ${n} conexões';
	@override String get footerOne => '.cockpit/databases.json · 1 conexão';
	@override String get noConnections => 'Nenhuma conexão ainda.';
	@override String get passwordRequired => 'Senha não encontrada no host. Abra esta conexão e digite-a de novo — ela fica salva na máquina que executa o banco, não nesta.';
}

// Path: cockpit.dbNeo4jView
class _Translations$cockpit$dbNeo4jView$pt_BR extends Translations$cockpit$dbNeo4jView$en {
	_Translations$cockpit$dbNeo4jView$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get run => 'Executar';
	@override String get runHint => 'Executar (⌘↵ / Ctrl+Enter)';
	@override String get queryHint => 'MATCH (n) RETURN n LIMIT 25';
	@override String get saveQueryAs => 'Salvar como';
	@override String get noConnections => 'Nenhuma conexão Neo4j ou Grafeo';
	@override String get selectConnection => 'Selecionar conexão';
	@override String get unsaved => 'Não salvo';
	@override String get saved => 'Salvo';
	@override String get parameters => 'Parâmetros';
	@override String get parametersHint => 'Objeto JSON, ex.: {"name": "Ana"}';
	@override String rowCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 linha',
		other: '${n} linhas',
	);
	@override String elapsed({required Object ms}) => '${ms} ms';
	@override String get noRows => 'A consulta não retornou linhas.';
	@override String get notRun => 'Escreva uma consulta Cypher e execute.';
	@override String get table => 'Tabela';
	@override String get json => 'JSON';
	@override String get copy => 'Copiar';
	@override String get copied => 'Copiado';
	@override String get columnsAlphabetical => 'Colunas em ordem alfabética — o conector não preserva a ordem do RETURN. Use aliases com AS.';
	@override String get graph => 'Grafo';
	@override String nodeCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 nó',
		other: '${n} nós',
	);
	@override String relCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 relacionamento',
		other: '${n} relacionamentos',
	);
	@override String get connectNodes => 'Conectar nós';
	@override String get connectNodesHint => 'Busca também os relacionamentos entre os nós retornados (como o Neo4j Browser).';
	@override String get fit => 'Ajustar à tela';
	@override String get node => 'Nó';
	@override String get relationship => 'Relacionamento';
	@override String get idLabel => 'id';
	@override String get noGraph => 'Sem nós ou relacionamentos neste resultado. Troque para JSON ou Tabela.';
	@override String get noProperties => 'Sem propriedades.';
}

// Path: cockpit.dbMongoView
class _Translations$cockpit$dbMongoView$pt_BR extends Translations$cockpit$dbMongoView$en {
	_Translations$cockpit$dbMongoView$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get deleteDocumentTitle => 'Excluir documento';
	@override String deleteDocumentMessage({required Object id, required Object collection}) => 'Excluir o documento com _id ${id} de "${collection}"?';
	@override String get filterHint => 'Filtro — JSON, ex.: {"status": "active"}';
	@override String docCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 doc',
		other: '${n} docs',
	);
	@override String get refresh => 'Atualizar';
	@override String get insertDocument => 'Inserir documento';
	@override String get noDocuments => 'Nenhum documento nesta coleção.';
	@override String get noDocumentsMatch => 'Nenhum documento corresponde a este filtro.';
	@override String get loadMore => 'Carregar mais';
	@override String get edit => 'Editar';
	@override String get insert => 'Inserir';
}

// Path: cockpit.dbConnectionDialog
class _Translations$cockpit$dbConnectionDialog$pt_BR extends Translations$cockpit$dbConnectionDialog$en {
	_Translations$cockpit$dbConnectionDialog$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get chooseFileTitle => 'Escolher banco SQLite';
	@override String get file => 'Arquivo';
	@override String get chooseFilePlaceholder => 'Escolha um arquivo SQLite…';
	@override String get name => 'Nome';
	@override String get password => 'Senha';
	@override String get savePassword => 'Salvar senha';
	@override String get allowWrites => 'Permitir escrita (agentes)';
	@override String get allowWritesHint => 'desligado = agentes só leem via CLI';
	@override String get visibleToAgents => 'Visível para agentes';
	@override String get visibleToAgentsHint => 'desligado = oculto da CLI, só na GUI';
	@override String get testing => 'Testando conexão…';
	@override String get connectionOk => 'Conexão OK';
	@override String get connectionFailed => 'Falha na conexão';
	@override String get editTitle => 'Editar conexão';
	@override String get newTitle => 'Nova conexão';
	@override String get connectionString => 'Connection string';
	@override String get invalidUrl => 'URL de conexão inválida.';
	@override String get sshTunnel => 'Túnel SSH';
	@override String get sshHost => 'Host SSH';
	@override String get sshPort => 'Porta SSH';
	@override String get sshUser => 'Usuário SSH';
	@override String get privateKey => 'Chave privada';
	@override String get choosePrivateKeyPlaceholder => 'Escolha uma chave privada…';
	@override String get choosePrivateKeyDialogTitle => 'Escolher chave privada SSH';
	@override String get keyPassphrase => 'Senha da chave';
	@override String get savePassphrase => 'Salvar senha da chave';
	@override String get passwordOnHost => 'A senha fica salva no host, não nesta máquina.';
	@override String get chooseGraphFileTitle => 'Escolher banco Grafeo';
	@override String get chooseGraphFilePlaceholder => 'Escolha um arquivo Grafeo…';
}

// Path: cockpit.sshPrompts
class _Translations$cockpit$sshPrompts$pt_BR extends Translations$cockpit$sshPrompts$en {
	_Translations$cockpit$sshPrompts$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get unknownSshHostTitle => 'Host SSH desconhecido';
	@override String neverConnected({required Object endpoint}) => 'O Cockpit nunca se conectou a ${endpoint} antes.';
	@override String get trustHint => 'Confie apenas se esta fingerprint corresponder ao servidor. Você pode verificar no servidor com:';
	@override String get trust => 'Confiar';
	@override String get sshKeyPassphraseTitle => 'Senha da chave SSH';
	@override String unlockMessage({required Object keyPath, required Object connectionName}) => 'Desbloqueie ${keyPath} para conectar "${connectionName}".';
	@override String get keptInMemoryHint => 'Mantida em memória até o Cockpit fechar. Para permitir que agentes usem esta conexão, ative "Salvar senha da chave" na conexão.';
	@override String get unlock => 'Desbloquear';
}

// Path: cockpit.projectsRail
class _Translations$cockpit$projectsRail$pt_BR extends Translations$cockpit$projectsRail$en {
	_Translations$cockpit$projectsRail$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get workspaces => 'Workspaces';
	@override String get keepAwakeOn => 'Mantendo este computador acordado para acesso remoto. Clique para deixá-lo dormir de novo.';
	@override String get keepAwakeOff => 'Manter este computador acordado para acesso remoto. Desliga sozinho quando o Cockpit reinicia.';
	@override String get keepAwakeBattery => 'Acordado na bateria. Isso consome a bateria.';
	@override String get keepAwakeLid => 'Fechar a tampa do notebook continua colocando-o para dormir.';
	@override String get newWorkspace => 'Novo workspace';
	@override String get settings => 'Configurações';
	@override String get mergeToParent => 'Mesclar no pai';
	@override String get updateFromParent => 'Atualizar a partir do pai';
	@override String get forkWorktree => 'Criar worktree derivada';
	@override String get copyBranch => 'Nome da branch';
	@override String get copyPath => 'Caminho';
	@override String publishBranch({required Object branch, required Object remote}) => 'Publicar ${branch} em ${remote} e configurar o rastreamento da branch remota?';
	@override String get chooseRemote => 'Escolha um remoto';
	@override String get noRemote => 'Este repositório não tem remotos.';
	@override String get branchChanged => 'A worktree não está mais nesta branch. Atualize e tente novamente.';
	@override String get noUpstream => 'Esta branch não tem upstream. Faça push primeiro ou configure o rastreamento no Git.';
	@override String openFailed({required Object path}) => 'Não foi possível abrir ${path}.';
	@override String get remove => 'Remover';
	@override String get moveToRealm => 'Mover para realm';
	@override String get copyWorkspaceId => 'ID do workspace';
	@override String get rename => 'Renomear';
	@override String get close => 'Fechar';
	@override String get newRealm => 'Novo realm…';
	@override String get manageRealms => 'Gerenciar realms…';
	@override String get noWorkspaces => 'Nenhum workspace ainda.';
	@override String get sync => 'Sincronizar';
	@override String get pull => 'Pull';
	@override String get push => 'Push';
	@override String get switchBranch => 'Trocar branch…';
	@override String get createWorktree => 'Criar worktree';
	@override String terminalCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 terminal aberto',
		other: '${n} terminais abertos',
	);
	@override String worktreeCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: '1 worktree',
		other: '${n} worktrees',
	);
	@override String get expandWorktrees => 'Expandir worktrees';
	@override String get collapseWorktrees => 'Recolher worktrees';
}

// Path: cockpit.findBar
class _Translations$cockpit$findBar$pt_BR extends Translations$cockpit$findBar$en {
	_Translations$cockpit$findBar$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get find => 'Buscar';
	@override String get matchCase => 'Diferenciar maiúsculas';
	@override String get wholeWord => 'Palavra inteira';
	@override String get useRegex => 'Usar expressão regular';
	@override String get previous => 'Anterior (⇧⏎)';
	@override String get next => 'Próximo (⏎)';
	@override String get close => 'Fechar (Esc)';
	@override String get badPattern => 'Padrão inválido';
	@override String counter({required Object current, required Object total}) => '${current} de ${total}';
	@override String get noResults => 'Nenhum resultado';
}

// Path: cockpit.contentSearch
class _Translations$cockpit$contentSearch$pt_BR extends Translations$cockpit$contentSearch$en {
	_Translations$cockpit$contentSearch$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get sectionSearch => 'BUSCA';
	@override String get searchInFiles => 'Buscar nos arquivos';
	@override String get matchCase => 'Diferenciar maiúsculas';
	@override String get wholeWord => 'Palavra inteira';
	@override String get useRegex => 'Usar expressão regular';
	@override String get invalidRegex => 'Expressão regular inválida.';
	@override String get typeToSearch => 'Digite para buscar em todos os arquivos.';
	@override String get searching => 'Buscando…';
	@override String get noResults => 'Nenhum resultado.';
}

// Path: cockpit.topbar
class _Translations$cockpit$topbar$pt_BR extends Translations$cockpit$topbar$en {
	_Translations$cockpit$topbar$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get collapseSidebar => 'Recolher barra lateral';
	@override String get toggleFiles => 'Mostrar/ocultar arquivos';
	@override String get filesUnavailable => 'Arquivos indisponíveis no Cockpit';
	@override String get hideKeyboard => 'Baixar teclado';
}

// Path: cockpit.tasks
class _Translations$cockpit$tasks$pt_BR extends Translations$cockpit$tasks$en {
	_Translations$cockpit$tasks$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get hotReload => 'Hot reload';
	@override String get hotRestart => 'Hot restart';
	@override String get toggleDebugPaint => 'Alternar debug paint';
	@override String get togglePlatform => 'Alternar plataforma';
	@override String get quit => 'Sair';
}

// Path: cockpit.notifications
class _Translations$cockpit$notifications$pt_BR extends Translations$cockpit$notifications$en {
	_Translations$cockpit$notifications$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get agentFinished => 'Agente terminou';
	@override String get open => 'Abrir';
	@override String get agentNeedsAction => 'Agente precisa de você';
}

// Path: cockpit.terminalLink
class _Translations$cockpit$terminalLink$pt_BR extends Translations$cockpit$terminalLink$en {
	_Translations$cockpit$terminalLink$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get open => 'Abrir';
	@override String get revealFinder => 'Mostrar no Finder';
	@override String get revealExplorer => 'Mostrar no Explorer';
	@override String get revealFolder => 'Abrir pasta';
	@override String get copyPath => 'Copiar caminho';
	@override String get openLink => 'Abrir link';
	@override String get copyLink => 'Copiar link';
}

// Path: cockpit.terminal
class _Translations$cockpit$terminal$pt_BR extends Translations$cockpit$terminal$en {
	_Translations$cockpit$terminal$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String cwdFallbackWarning({required Object requested, required Object path}) => 'Aviso: a pasta "${requested}" não existe. Este terminal abriu em "${path}".';
	@override String workspaceEnvTracked({required Object keys}) => 'Aviso: o .env.cockpit está rastreado pelo git (veio com o repositório). Injetado: ${keys}';
}

// Path: cockpit.remoteHost
class _Translations$cockpit$remoteHost$pt_BR extends Translations$cockpit$remoteHost$en {
	_Translations$cockpit$remoteHost$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get addHost => 'Adicionar host remoto';
	@override String get hostName => 'Nome';
	@override String get sshTarget => 'Destino SSH (usuário@host)';
	@override String connecting({required Object host}) => 'Conectando a ${host}…';
	@override String get openingTunnel => 'Túnel SSH';
	@override String get installingServer => 'Instalando servidor';
	@override String handshake({required Object version}) => 'Servidor ${version}';
	@override String get loadingWorkspace => 'Carregando workspace…';
	@override String reconnecting({required Object host}) => 'Reconectando a ${host}…';
	@override String offline({required Object host}) => '${host} offline';
	@override String get remove => 'Remover';
	@override String get reconnect => 'Reconectar';
	@override String get installServer => 'Instalar servidor';
	@override String errSshUnreachable({required Object host}) => 'Não foi possível alcançar ${host} via SSH. Está ligado e com o Login Remoto ativado?';
	@override String errInstallFailed({required Object host}) => 'Não foi possível instalar o servidor em ${host}.';
	@override String get errVersionMismatch => 'Versão do servidor incompatível; atualize-o.';
	@override String errDetail({required Object detail}) => 'Detalhes: ${detail}';
	@override String pickFolderTitle({required Object host}) => 'Abrir pasta em ${host}';
	@override String get openHere => 'Abrir aqui';
	@override String get emptyFolder => 'Sem subpastas';
	@override String get newLocal => 'Local';
	@override String get newRemote => 'Remoto';
	@override String get chooseHost => 'Escolher um host';
	@override String get newHostEntry => 'Novo host…';
	@override String get editHost => 'Editar host';
	@override String get userLabel => 'Usuário';
	@override String get hostLabel => 'Host / IP';
	@override String get portLabel => 'Porta';
	@override String get authLabel => 'Autenticação';
	@override String get authKey => 'Chave SSH';
	@override String get authPassword => 'Senha';
	@override String get passwordLabel => 'Senha';
	@override String get passwordKeep => 'Deixe em branco para manter a atual';
	@override String get errUser => 'Usuário obrigatório';
	@override String get errHost => 'Host obrigatório';
	@override String get errPassword => 'Senha obrigatória';
	@override String get identityChoose => 'Escolher…';
	@override String get identityEmpty => 'Nenhuma chave selecionada';
	@override String get identityDialogTitle => 'Selecione a chave privada SSH';
	@override String get errIdentity => 'Escolha a chave privada para autenticar.';
	@override String errHostKeyUnknown({required Object host}) => 'O Cockpit ainda não confia em ${host}. Conecte de novo e confirme o fingerprint.';
	@override String errHostKeyChanged({required Object host}) => '${host} está apresentando uma chave SSH diferente da guardada. Se você não reinstalou essa máquina, pare e verifique — se reinstalou, remova a entrada antiga do ~/.ssh/known_hosts.';
	@override String errHostBundleMissing({required Object host}) => '${host} é Windows mas não tem o Cockpit instalado. O servidor remoto é instalado a partir do bundle do Cockpit que já está naquela máquina — instale o Cockpit lá e tente de novo.';
	@override String errHostUnknownOs({required Object host}) => 'Não foi possível identificar o sistema de ${host}. A conta pode ter shell restrito, ou nenhum shell.';
	@override String get errIdentityPublic => 'Só a chave pública está aqui. Isso só funciona se a privada estiver no seu agente SSH; senão, escolha a privada (mesmo nome, sem .pub).';
	@override String get errIdentityNotKey => 'Esse arquivo não parece uma chave privada.';
	@override String get errIdentityMissingFile => 'Esse arquivo não existe mais.';
	@override String get errIdentityUnreadable => 'Não foi possível ler esse arquivo.';
}

// Path: cockpit.browserPane
class _Translations$cockpit$browserPane$pt_BR extends Translations$cockpit$browserPane$en {
	_Translations$cockpit$browserPane$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get back => 'Voltar';
	@override String get forward => 'Avançar';
	@override String get reload => 'Recarregar';
	@override String get urlHint => 'Digite a URL ou endereço';
	@override String get go => 'Ir';
}

// Path: cockpit.documentWindow
class _Translations$cockpit$documentWindow$pt_BR extends Translations$cockpit$documentWindow$en {
	_Translations$cockpit$documentWindow$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get mediaNotSupported => 'Áudio e vídeo abrem na janela principal do Cockpit.';
	@override String fileNotFound({required Object path}) => 'Arquivo não encontrado: ${path}';
}

// Path: cockpit.gallery
class _Translations$cockpit$gallery$pt_BR extends Translations$cockpit$gallery$en {
	_Translations$cockpit$gallery$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override late final _Translations$cockpit$gallery$board$pt_BR board = _Translations$cockpit$gallery$board$pt_BR._(_root);
	@override String get intro => 'Documentos especiais do Cockpit para que você tenha o visual do que o agente de IA esteja fazendo.';
	@override String get createErrorTitle => 'Não foi possível criar o arquivo';
	@override late final _Translations$cockpit$gallery$dbQuery$pt_BR dbQuery = _Translations$cockpit$gallery$dbQuery$pt_BR._(_root);
	@override late final _Translations$cockpit$gallery$cypherQuery$pt_BR cypherQuery = _Translations$cockpit$gallery$cypherQuery$pt_BR._(_root);
	@override late final _Translations$cockpit$gallery$kanban$pt_BR kanban = _Translations$cockpit$gallery$kanban$pt_BR._(_root);
	@override late final _Translations$cockpit$gallery$layout$pt_BR layout = _Translations$cockpit$gallery$layout$pt_BR._(_root);
	@override late final _Translations$cockpit$gallery$httpRequest$pt_BR httpRequest = _Translations$cockpit$gallery$httpRequest$pt_BR._(_root);
	@override late final _Translations$cockpit$gallery$html$pt_BR html = _Translations$cockpit$gallery$html$pt_BR._(_root);
	@override late final _Translations$cockpit$gallery$tasks$pt_BR tasks = _Translations$cockpit$gallery$tasks$pt_BR._(_root);
	@override late final _Translations$cockpit$gallery$notebook$pt_BR notebook = _Translations$cockpit$gallery$notebook$pt_BR._(_root);
	@override late final _Translations$cockpit$gallery$workspaceEnv$pt_BR workspaceEnv = _Translations$cockpit$gallery$workspaceEnv$pt_BR._(_root);
	@override late final _Translations$cockpit$gallery$panel$pt_BR panel = _Translations$cockpit$gallery$panel$pt_BR._(_root);
	@override late final _Translations$cockpit$gallery$orchestration$pt_BR orchestration = _Translations$cockpit$gallery$orchestration$pt_BR._(_root);
}

// Path: cockpit.notebook
class _Translations$cockpit$notebook$pt_BR extends Translations$cockpit$notebook$en {
	_Translations$cockpit$notebook$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get notes => 'Notas';
	@override String get newNote => 'Nova nota';
	@override String get searchPlaceholder => 'Buscar notas';
	@override String get empty => 'Nenhuma nota ainda. Crie uma, ou peça pro agente escrever aqui.';
	@override String get noMatch => 'Nenhuma nota bate com o filtro.';
	@override String get selectNote => 'Selecione uma nota';
	@override String get reload => 'Recarregar do disco';
	@override String get untagged => 'sem tag';
	@override String get saveFailed => 'Não foi possível salvar a nota';
	@override String get createFailed => 'Não foi possível criar a nota';
	@override String get addTag => 'adicionar tag';
	@override String get untitled => 'Sem título';
	@override String get deleteNote => 'Apagar nota';
	@override String deleteConfirm({required Object name}) => 'Mover “${name}” pra lixeira?';
	@override String get imageFailed => 'Não foi possível salvar a imagem';
	@override late final _Translations$cockpit$notebook$format$pt_BR format = _Translations$cockpit$notebook$format$pt_BR._(_root);
	@override String get backlinks => 'Citada em';
	@override String get renameTag => 'Renomear tag';
	@override String get deleteTag => 'Apagar tag';
	@override String deleteTagConfirm({required Object name, required Object count}) => 'Remover “${name}” de ${count} notas? As notas ficam.';
	@override String get showList => 'Mostrar lista de notas';
	@override String get hideList => 'Ocultar lista de notas';
}

// Path: cockpit.layoutPreview
class _Translations$cockpit$layoutPreview$pt_BR extends Translations$cockpit$layoutPreview$en {
	_Translations$cockpit$layoutPreview$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get applyFailedTitle => 'Não foi possível aplicar o layout';
	@override String get applyInCockpit => 'Aplicar no Cockpit';
	@override String get applyNewWorkspace => 'Abrir como novo workspace';
	@override String applyTo({required Object workspace}) => 'Aplicar em ${workspace}';
	@override String get autorunWorktree => 'autorun: worktree. Este layout também é aplicado sozinho quando você cria uma worktree do workspace onde ele está.';
	@override String get command => 'Comando';
	@override String get folder => 'Pasta';
	@override String get noCommand => 'sem comando, abre um shell';
	@override String get replaceConfirm => 'Substituir layout';
	@override String replaceMessage({required Object n}) => '${n} abas abertas deste workspace serão fechadas, inclusive as com trabalho em andamento.';
	@override String replaceTitle({required Object workspace}) => 'Substituir o layout de ${workspace}?';
	@override String get skippedTitle => 'Não criados neste sistema';
	@override String get splitDown => 'divide abaixo';
	@override String get splitRight => 'divide à direita';
	@override String get splitTab => 'aba';
	@override String subtitle({required Object n}) => 'Este layout abre ${n} terminais. Leia os comandos antes de aplicar.';
}

// Path: cockpit.telemetry
class _Translations$cockpit$telemetry$pt_BR extends Translations$cockpit$telemetry$en {
	_Translations$cockpit$telemetry$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get tooltip => 'Telemetria';
	@override String get title => 'Telemetria';
	@override String liveRuns({required Object n}) => '${n} ativos';
	@override String get noWorkspace => 'Abra um workspace para ver a telemetria dele.';
	@override String get empty => 'Nada aqui ainda.';
	@override String get emptyFiltered => 'Nada aqui ainda.';
	@override String get searchHint => 'Filtrar casos';
	@override String get chipOpen => 'Abertos';
	@override String get chipNew => 'Novos';
	@override String get chipResolved => 'Resolvidos';
	@override String get chipIgnored => 'Ignorados';
	@override String get chipWarnings => 'Avisos';
	@override String get tagNew => 'novo';
	@override String get tagRegression => 'regressão';
	@override String get tagResolved => 'resolvido';
	@override String get tagIgnored => 'ignorado';
	@override String get srcTask => 'task';
	@override String get srcWrapper => 'cockpit telemetry';
	@override String run({required Object id}) => 'run ${id}';
	@override String get resolve => 'Marcar resolvido';
	@override String get ignore => 'Ignorar (some para os agentes também)';
	@override String get reopen => 'Reabrir';
	@override String get clear => 'Limpar ocorrências';
	@override String get clearRun => 'Limpar este run';
	@override String get clearProject => 'Limpar projeto';
	@override String openFile({required Object location}) => 'Abrir ${location}';
	@override String get showInTerminal => 'Ver no terminal';
	@override String get copyCommand => 'Copiar comando da CLI';
	@override String get copied => 'Copiado';
	@override String get statusOpen => 'Aberto';
	@override String get statusResolved => 'Resolvido';
	@override String get statusIgnored => 'Ignorado';
	@override String get occurrences => 'Ocorrências';
	@override String inRuns({required Object n}) => 'em ${n} runs';
	@override String get first => 'Primeira';
	@override String get last => 'Última';
	@override String get origin => 'Origem';
	@override String get sectionStack => 'Stack';
	@override String get stackHint => 'frames do projeto em destaque · clique abre o arquivo';
	@override String get sectionCorrelated => 'Log correlacionado';
	@override String get correlatedHint => 'o JSON mais próximo antes do erro, no mesmo run';
	@override String get none => 'nenhum';
	@override String get sectionRuns => 'Ocorrências por run';
	@override String get runsHint => 'mesma chave (cwd, comando): é assim que novo e regressão são calculados';
	@override String get sectionContext => 'Contexto cru';
	@override String get contextHint => 'linhas do terminal ao redor da última ocorrência';
	@override String get current => 'atual';
	@override String fingerprintHint({required Object location}) => 'fingerprint = tipo + mensagem normalizada + ${location}';
	@override String get blameUncommitted => 'alterado no working tree';
	@override String blameCommit({required Object ago, required Object sha}) => 'alterado ${ago} (${sha})';
	@override String get justNow => 'agora';
	@override String minutesAgo({required Object n}) => 'há ${n} min';
	@override String hoursAgo({required Object n}) => 'há ${n} h';
	@override String daysAgo({required Object n}) => 'há ${n} d';
	@override String get resolvedToast => 'Resolvido. Se voltar num run futuro, reaparece como regressão.';
	@override String get ignoredToast => 'Ignorado. Os agentes não veem mais (salvo --include-ignored).';
	@override String get clearedToast => 'Ocorrências apagadas. As regras de triagem ficam.';
	@override String get byHuman => 'por você';
	@override String get byAgent => 'pelo agente';
	@override String caseTabTitle({required Object type, required Object file}) => '${type} · ${file}';
	@override String get srcApp => 'App';
	@override String get chipApp => 'Cockpit';
}

// Path: cockpit.panelView
class _Translations$cockpit$panelView$pt_BR extends Translations$cockpit$panelView$en {
	_Translations$cockpit$panelView$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get unavailable => 'Painéis precisam da web view embutida, que ainda não existe no Linux.';
	@override String get openInBrowser => 'Abrir no navegador';
	@override String get openAsHtml => 'Abrir como HTML';
}

// Path: cockpit.cloneRepoDialog
class _Translations$cockpit$cloneRepoDialog$pt_BR extends Translations$cockpit$cloneRepoDialog$en {
	_Translations$cockpit$cloneRepoDialog$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get menuItem => 'Clonar repositório';
	@override String get title => 'Clonar repositório Git';
	@override String get urlLabel => 'URL do repositório (SSH ou HTTPS)';
	@override String get urlPlaceholder => 'git@github.com:org/repo.git';
	@override String get paste => 'Colar';
	@override String get parentLabel => 'Pasta de destino';
	@override String get choose => 'Escolher…';
	@override String get chooseParentDialogTitle => 'Escolha onde clonar o repositório';
	@override String get folderLabel => 'Nome da pasta';
	@override String targetPreview({required Object path}) => 'Clona em ${path}';
	@override String get errUrl => 'Cole uma URL Git SSH (git@host:org/repo.git) ou HTTPS.';
	@override String get errParent => 'Escolha uma pasta de destino existente.';
	@override String get errFolder => 'Nome da pasta obrigatório, sem / ou \.';
	@override String errExists({required Object path}) => '${path} já existe e não está vazia.';
	@override String get cloneAction => 'Clonar';
	@override String progressTitle({required Object name}) => 'Clonando ${name}';
	@override String get errFolderChars => 'O Windows não aceita < > : " | ? * em nome de pasta.';
	@override String errFolderReserved({required Object name}) => '"${name}" é um nome reservado no Windows.';
	@override String get errFolderTrailing => 'No Windows, nome de pasta não pode terminar com ponto ou espaço.';
	@override String get hintGitMissing => 'Git não encontrado. Instale e tente de novo: no macOS rode xcode-select --install (ou brew install git); no Windows instale o Git for Windows (git-scm.com).';
	@override String get hintXcodeTools => 'Faltam as Command Line Tools do macOS. Rode xcode-select --install no Terminal e tente de novo.';
	@override String get hintSshMissing => 'SSH indisponível para esta URL. Use a URL HTTPS ou instale o OpenSSH (o Git for Windows já traz um).';
	@override String get hintHostKey => 'A chave SSH do servidor não pôde ser verificada ou mudou. Confira o ~/.ssh/known_hosts antes de tentar de novo.';
	@override String get hintAuth => 'Acesso negado ou repositório não encontrado. No SSH, teste sua chave com ssh -T git@github.com; no HTTPS, entre pelo gerenciador de credenciais do Git (ou gh auth login).';
}

// Path: settings.language
class _Translations$settings$language$pt_BR extends Translations$settings$language$en {
	_Translations$settings$language$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Idioma';
	@override String get system => 'Sistema';
	@override String get english => 'Inglês';
	@override String get portugueseBr => 'Português (BR)';
	@override String get spanish => 'Espanhol';
	@override String get simplifiedChinese => '简体中文';
}

// Path: settings.page
class _Translations$settings$page$pt_BR extends Translations$settings$page$en {
	_Translations$settings$page$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override late final _Translations$settings$page$header$pt_BR header = _Translations$settings$page$header$pt_BR._(_root);
	@override late final _Translations$settings$page$nav$pt_BR nav = _Translations$settings$page$nav$pt_BR._(_root);
	@override late final _Translations$settings$page$explorer$pt_BR explorer = _Translations$settings$page$explorer$pt_BR._(_root);
	@override late final _Translations$settings$page$general$pt_BR general = _Translations$settings$page$general$pt_BR._(_root);
	@override late final _Translations$settings$page$diagnostics$pt_BR diagnostics = _Translations$settings$page$diagnostics$pt_BR._(_root);
	@override late final _Translations$settings$page$storage$pt_BR storage = _Translations$settings$page$storage$pt_BR._(_root);
	@override late final _Translations$settings$page$terminal$pt_BR terminal = _Translations$settings$page$terminal$pt_BR._(_root);
	@override late final _Translations$settings$page$appearance$pt_BR appearance = _Translations$settings$page$appearance$pt_BR._(_root);
	@override late final _Translations$settings$page$notifications$pt_BR notifications = _Translations$settings$page$notifications$pt_BR._(_root);
	@override late final _Translations$settings$page$shortcuts$pt_BR shortcuts = _Translations$settings$page$shortcuts$pt_BR._(_root);
	@override late final _Translations$settings$page$languages$pt_BR languages = _Translations$settings$page$languages$pt_BR._(_root);
	@override late final _Translations$settings$page$automations$pt_BR automations = _Translations$settings$page$automations$pt_BR._(_root);
}

// Path: settings.remoteHosts
class _Translations$settings$remoteHosts$pt_BR extends Translations$settings$remoteHosts$en {
	_Translations$settings$remoteHosts$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Hosts remotos';
	@override String get description => 'Máquinas que você acessa por SSH. Adicionar um host aqui é o mesmo que adicionar pelo menu "+" do workspace.';
	@override String get empty => 'Nenhum host remoto ainda.';
	@override String get add => 'Adicionar host';
	@override String get edit => 'Editar';
	@override String get reconnect => 'Reconectar';
	@override String get remove => 'Remover';
	@override String get removeTitle => 'Remover host';
	@override String removeMessage({required Object name}) => 'Remover "${name}" e todos os workspaces dele? Nada é apagado no host.';
	@override String workspacesCount({required Object count}) => '${count} workspace(s)';
	@override String get deviceKeyTitle => 'Chave deste dispositivo';
	@override String get deviceKeyDesc => 'Adicione esta chave pública ao ~/.ssh/authorized_keys do host para este dispositivo poder conectar.';
	@override String get deviceKeyCopy => 'Copiar chave pública';
	@override String get deviceKeyCopied => 'Chave pública copiada';
	@override String get statusConnected => 'Conectado';
	@override String get statusConnecting => 'Conectando…';
	@override String get statusReconnecting => 'Reconectando…';
	@override String get statusOffline => 'Offline';
	@override String get statusIdle => 'Não conectado';
	@override String get helpTitle => 'Como funciona';
	@override String get helpBody => 'O Cockpit conecta na sua máquina por SSH e fala com um servidor pequeno que roda os terminais, arquivos e git lá. O host precisa ter o Cockpit (desktop) ou o cockpit-server instalado e rodando, e a chave pública deste dispositivo adicionada no ~/.ssh/authorized_keys dele.';
}

// Path: automation.error
class _Translations$automation$error$pt_BR extends Translations$automation$error$en {
	_Translations$automation$error$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String unavailable({required Object harness}) => '${harness} não está instalado ou não está no PATH.';
	@override String modelUnavailable({required Object model, required Object harness}) => 'O modelo "${model}" não está disponível para ${harness}. Escolha outro modelo em Configurações.';
	@override String authentication({required Object harness, required Object detail}) => '${harness}: ${detail}';
	@override String timeout({required Object harness, required Object seconds}) => '${harness} não respondeu em ${seconds} segundos.';
	@override String get cancelled => 'A geração da mensagem de commit foi cancelada.';
	@override String process({required Object harness, required Object detail}) => '${harness}: ${detail}';
	@override String processNoDetail({required Object harness}) => '${harness} não conseguiu gerar uma mensagem de commit.';
	@override String get invalidResponse => 'A automação devolveu uma mensagem de commit vazia.';
	@override String get busy => 'Já há uma mensagem de commit sendo gerada.';
	@override String get unknown => 'A automação não conseguiu gerar uma mensagem de commit.';
	@override String get noWorkspace => 'Nenhum workspace selecionado.';
	@override String get fileOutsideWorkspace => 'O arquivo está fora das raízes do workspace.';
	@override String fileUnreadable({required Object detail}) => 'Não foi possível ler o arquivo: ${detail}';
	@override String get binaryFile => 'Não é possível gerar mensagem de commit para um arquivo binário.';
	@override String get noFileChanges => 'Não há mudanças a descrever neste arquivo.';
	@override String get noStagedChanges => 'Não há mudanças no stage a descrever.';
	@override String get multipleRepositories => 'As mudanças no stage pertencem a repositórios diferentes. Gere uma de cada vez.';
	@override String get diffUnavailable => 'Não foi possível ler o diff.';
	@override String get notConfigured => 'Configure um harness de mensagem de commit em Configurações.';
}

// Path: fileOperation.error
class _Translations$fileOperation$error$pt_BR extends Translations$fileOperation$error$en {
	_Translations$fileOperation$error$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String alreadyExists({required Object name}) => 'Já existe: “${name}”.';
	@override String notFound({required Object name}) => 'Não encontrado: “${name}”.';
	@override String get invalidPath => 'Caminho inválido.';
	@override String get emptyName => 'O nome não pode ficar vazio.';
	@override String get noWorkspace => 'Nenhum workspace selecionado.';
	@override String get cannotMoveIntoItself => 'Não é possível mover uma pasta para dentro dela mesma.';
	@override String get clipboardEmpty => 'A área de transferência está vazia.';
	@override String get notScratchTab => 'Esta aba não é um arquivo temporário.';
	@override String get writeFailed => 'Não foi possível gravar o arquivo.';
	@override String get formatterEmptyCommand => 'Comando de formatação vazio.';
	@override String get formatterMissingPlaceholder => 'O comando de formatação precisa incluir o placeholder %FILE%.';
	@override String get formatterTimeout => 'O formatador excedeu o tempo limite.';
	@override String formatterExitCode({required Object code}) => 'O formatador saiu com código ${code}.';
	@override String get formatterFailed => 'Não foi possível executar o formatador.';
	@override String osFailure({required Object detail}) => '${detail}';
	@override String get nameHasSlash => 'O nome não pode conter “/”.';
	@override String get invalidName => 'Nome inválido.';
	@override String get remoteDropUnsupported => 'Soltar arquivos num workspace remoto ainda não é suportado.';
}

// Path: theme.error
class _Translations$theme$error$pt_BR extends Translations$theme$error$en {
	_Translations$theme$error$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get io => 'Não foi possível ler ou gravar o arquivo do tema.';
	@override String ioDetail({required Object detail}) => 'Não foi possível ler ou gravar o arquivo do tema: ${detail}';
	@override String malformedJson({required Object detail}) => 'Este arquivo não é um JSON válido: ${detail}';
	@override String get invalidTheme => 'Este arquivo não é um tema válido.';
	@override String get reservedId => 'Este tema usa o id de um tema nativo. Mude o "id" no arquivo e importe de novo.';
	@override String notAnObject({required Object field}) => 'Esperava um objeto em "${field}".';
	@override String missingField({required Object field}) => 'Falta o campo obrigatório "${field}".';
	@override String badColor({required Object value, required Object field}) => '"${value}" em "${field}" não é uma cor. Use #RGB, #RRGGBB ou #RRGGBBAA.';
	@override String unknownBase({required Object value}) => 'Tema base "${value}" desconhecido em "extends".';
	@override String get noVariants => 'O tema não declara nenhum variant. Adicione "dark", "light" ou os dois em "variants".';
}

// Path: cockpit.httpView.error
class _Translations$cockpit$httpView$error$pt_BR extends Translations$cockpit$httpView$error$en {
	_Translations$cockpit$httpView$error$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Falha no request';
	@override String get noRequest => 'Nenhum request encontrado na posição do cursor.';
	@override String invalidUrl({required Object url}) => 'URL inválida: ${url}';
	@override String unresolvedVariable({required Object name}) => 'A variável {{${name}}} não tem valor. Declare com @${name} = … neste arquivo.';
	@override String bodyFileMissing({required Object path}) => 'Arquivo de corpo não encontrado: ${path}';
	@override String bodyFileUnreadable({required Object path, required Object detail}) => 'Não foi possível ler o arquivo de corpo ${path}: ${detail}';
	@override String connectionFailed({required Object detail}) => 'Não foi possível alcançar o servidor: ${detail}';
	@override String get connectionFailedNoDetail => 'Não foi possível alcançar o servidor.';
	@override String timeout({required Object seconds}) => 'O request estourou o tempo limite de ${seconds}s.';
	@override String responseTooLarge({required Object bytes}) => 'A resposta passou do limite de ${bytes} bytes.';
}

// Path: cockpit.kanbanView.deleteColumnDialog
class _Translations$cockpit$kanbanView$deleteColumnDialog$pt_BR extends Translations$cockpit$kanbanView$deleteColumnDialog$en {
	_Translations$cockpit$kanbanView$deleteColumnDialog$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String title({required Object name}) => 'Apagar “${name}”?';
	@override String message({required Object count}) => 'Esta coluna tem ${count}. Escolha o que acontece com eles.';
	@override String get moveCards => 'Mover pra coluna anterior';
	@override String get deleteAll => 'Apagar junto com a coluna';
	@override String get emptyMessage => 'Esta coluna está vazia.';
}

// Path: cockpit.gallery.board
class _Translations$cockpit$gallery$board$pt_BR extends Translations$cockpit$gallery$board$en {
	_Translations$cockpit$gallery$board$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get editObjectText => 'Editar texto';
	@override String get strokeWidth => 'Espessura da linha';
	@override String get selectedLineWidth => 'Espessura das linhas selecionadas';
	@override String get bringFront => 'Trazer para a frente';
	@override String get sendBack => 'Enviar para trás';
	@override String get menuChanged => 'A seleção mudou. Abra o menu novamente.';
	@override String get fileActions => 'Importar ou exportar';
	@override String get exportDocument => 'Exportar documento inteiro';
	@override String get exportSelection => 'Exportar seleção';
	@override String get appendBoard => 'Adicionar este documento ao canvas?';
	@override String get fitDocument => 'Enquadrar documento';
	@override String get fitSelection => 'Enquadrar seleção';
	@override String get diagramColor => 'Cor do desenho';
	@override String get themeColor => 'Padrão do tema';
	@override String get blue => 'Azul';
	@override String get green => 'Verde';
	@override String get amber => 'Âmbar';
	@override String get red => 'Vermelho';
	@override String get violet => 'Violeta';
	@override String get cyan => 'Ciano';
	@override String get emptyBoard => 'Escolha uma forma e clique ou arraste para desenhar.';
	@override String get arrowStart => 'Escolha a primeira forma ou arraste até o destino.';
	@override String get keyboardHelp => 'Tab seleciona · Setas movem · Shift ×10 · C conecta';
	@override String get moveHere => 'Mover para cá';
	@override String get moveDestination => 'Clique onde deseja posicionar a seleção · Esc cancela';
	@override String keyboardTarget({required Object target}) => 'Destino: ${target}. Tab troca, Enter conecta, Esc cancela.';
	@override String connectorEndpoints({required Object from, required Object to}) => 'De ${from} para ${to}';
	@override String get arrowEnd => 'Escolha a forma de destino.';
	@override String get diagramTypes => 'Tipos de diagrama';
	@override String get replaceSource => 'Substituir o código atual por este exemplo?';
	@override String get group => 'Agrupar';
	@override String get ungroup => 'Desagrupar';
	@override String get align => 'Alinhar ao topo';
	@override String get distribute => 'Distribuir horizontalmente';
	@override String get openFile => 'Abrir';
	@override String get exportFile => 'Exportar';
	@override String get importWarning => 'Importar formas e conectores editáveis? Estilos, grupos e detalhes de objetos podem mudar.';
	@override String get exportWarning => 'Exportar formas e conectores? A conversão simplifica estilos, grupos e desenhos Mermaid.';
	@override String get discard => 'Descartar';
	@override String get importMmd => 'Abrir arquivo Mermaid';
	@override String get exportMmd => 'Exportar código Mermaid';
	@override String get preview => 'Prévia';
	@override String get apply => 'Aplicar';
	@override String get title => 'Canvas Board';
	@override String get description => 'Desenhe fluxogramas e esboços';
	@override String get select => 'Selecionar';
	@override String get pan => 'Navegar';
	@override String get pencil => 'Lápis';
	@override String get text => 'Texto';
	@override String get note => 'Nota';
	@override String get process => 'Processo';
	@override String get decision => 'Decisão';
	@override String get arrow => 'Conector';
	@override String get advanced => 'Avançado';
	@override String get lane => 'Raia';
	@override String get container => 'Contêiner';
	@override String get service => 'Serviço';
	@override String get undo => 'Desfazer';
	@override String get delete => 'Excluir';
	@override String get label => 'Rótulo';
	@override String get labelChanged => 'Este texto mudou no arquivo. Copie seu rascunho antes de pressionar Esc para carregar o texto salvo.';
	@override String get objectDeleted => 'Este objeto foi excluído do arquivo. Copie seu rascunho antes de pressionar Esc para fechá-lo.';
	@override String get saveError => 'Falha ao salvar o board';
	@override String get reload => 'Recarregar';
}

// Path: cockpit.gallery.dbQuery
class _Translations$cockpit$gallery$dbQuery$pt_BR extends Translations$cockpit$gallery$dbQuery$en {
	_Translations$cockpit$gallery$dbQuery$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Consulta de banco';
	@override String get description => 'Editor SQL com grid de resultado, usando uma das conexões registradas.';
}

// Path: cockpit.gallery.cypherQuery
class _Translations$cockpit$gallery$cypherQuery$pt_BR extends Translations$cockpit$gallery$cypherQuery$en {
	_Translations$cockpit$gallery$cypherQuery$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Consulta Cypher';
	@override String get description => 'Editor Cypher com grid de resultado, usando uma conexão Neo4j ou Grafeo.';
}

// Path: cockpit.gallery.kanban
class _Translations$cockpit$gallery$kanban$pt_BR extends Translations$cockpit$gallery$kanban$en {
	_Translations$cockpit$gallery$kanban$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Quadro kanban';
	@override String get description => 'Colunas e cards gravados como markdown puro. Arraste, edite e comente.';
}

// Path: cockpit.gallery.layout
class _Translations$cockpit$gallery$layout$pt_BR extends Translations$cockpit$gallery$layout$en {
	_Translations$cockpit$gallery$layout$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Layout de panes';
	@override String get description => 'Terminais e splits para abrir de uma vez, estilo tmuxinator. Pode rodar sozinho em worktrees novas.';
}

// Path: cockpit.gallery.httpRequest
class _Translations$cockpit$gallery$httpRequest$pt_BR extends Translations$cockpit$gallery$httpRequest$en {
	_Translations$cockpit$gallery$httpRequest$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Requests HTTP';
	@override String get description => 'Escreva requests num arquivo e execute com a resposta ao lado.';
}

// Path: cockpit.gallery.html
class _Translations$cockpit$gallery$html$pt_BR extends Translations$cockpit$gallery$html$en {
	_Translations$cockpit$gallery$html$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Visual HTML';
	@override String get description => 'Uma página que o agente escreve e o Cockpit renderiza direto: mapa mental, diagrama, gráfico, o que precisar.';
}

// Path: cockpit.gallery.tasks
class _Translations$cockpit$gallery$tasks$pt_BR extends Translations$cockpit$gallery$tasks$en {
	_Translations$cockpit$gallery$tasks$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Tarefas';
	@override String get description => 'Comandos para rodar pelo painel de Tasks, como dev server, testes e build. Fica em .cockpit/tasks.json.';
}

// Path: cockpit.gallery.notebook
class _Translations$cockpit$gallery$notebook$pt_BR extends Translations$cockpit$gallery$notebook$en {
	_Translations$cockpit$gallery$notebook$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Caderno';
	@override String get description => 'Uma pasta de notas curtas com tags. O agente escreve, você lê e edita. Abre no Obsidian também.';
}

// Path: cockpit.gallery.workspaceEnv
class _Translations$cockpit$gallery$workspaceEnv$pt_BR extends Translations$cockpit$gallery$workspaceEnv$en {
	_Translations$cockpit$gallery$workspaceEnv$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Env do workspace';
	@override String get description => 'Variáveis injetadas em todo terminal deste workspace. Coloque tokens ou logins de API aqui em vez de colar no prompt do agente. Fica fora do git.';
}

// Path: cockpit.gallery.panel
class _Translations$cockpit$gallery$panel$pt_BR extends Translations$cockpit$gallery$panel$en {
	_Translations$cockpit$gallery$panel$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Painel';
	@override String get description => 'Uma página HTML com ponte para o app: os botões rodam comandos da CLI do Cockpit e do shell nesta máquina. Um playground para dashboards rápidos.';
}

// Path: cockpit.gallery.orchestration
class _Translations$cockpit$gallery$orchestration$pt_BR extends Translations$cockpit$gallery$orchestration$en {
	_Translations$cockpit$gallery$orchestration$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Agent Orchestration';
	@override String get description => 'Gerencie boxes de terminais e suas conexões em um documento portátil por worktree.';
}

// Path: cockpit.notebook.format
class _Translations$cockpit$notebook$format$pt_BR extends Translations$cockpit$notebook$format$en {
	_Translations$cockpit$notebook$format$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get bold => 'Negrito (⌘B)';
	@override String get italic => 'Itálico (⌘I)';
	@override String get strike => 'Riscado';
	@override String get heading1 => 'Título 1';
	@override String get heading2 => 'Título 2';
	@override String get heading3 => 'Título 3';
	@override String get bullets => 'Lista';
	@override String get numbered => 'Lista numerada';
	@override String get checklist => 'Checklist';
	@override String get quote => 'Citação';
	@override String get code => 'Código inline (⌘E)';
	@override String get codeBlock => 'Bloco de código';
	@override String get link => 'Link (⌘K)';
	@override String get rule => 'Divisor';
	@override String get noteLink => 'Link pra uma nota ([[…]])';
	@override String get noteLinkSearch => 'Buscar notas';
	@override String get image => 'Inserir imagem…';
}

// Path: settings.page.header
class _Translations$settings$page$header$pt_BR extends Translations$settings$page$header$en {
	_Translations$settings$page$header$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get back => 'Voltar';
	@override String get title => 'Configurações';
}

// Path: settings.page.nav
class _Translations$settings$page$nav$pt_BR extends Translations$settings$page$nav$en {
	_Translations$settings$page$nav$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get explorer => 'Explorer';
	@override String get general => 'Geral';
	@override String get appearance => 'Aparência';
	@override String get terminal => 'Terminal';
	@override String get language => 'Linguagem';
	@override String get shortcuts => 'Atalhos';
	@override String get notifications => 'Notificações';
	@override String get automations => 'Automações';
	@override String get remoteHosts => 'Hosts remotos';
}

// Path: settings.page.explorer
class _Translations$settings$page$explorer$pt_BR extends Translations$settings$page$explorer$en {
	_Translations$settings$page$explorer$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get sectionNesting => 'Aninhamento de arquivos';
	@override String get enabledTitle => 'Ativar aninhamento';
	@override String get enabledDesc => 'Agrupa arquivos relacionados sob o arquivo principal.';
	@override String get autoExpandTitle => 'Expandir automaticamente';
	@override String get autoExpandDesc => 'Abre os grupos aninhados ao carregar o explorer.';
	@override String get newPattern => 'Novo padrão';
	@override String get patternsTitle => 'Patterns';
	@override String get patternsDesc => 'Pattern do arquivo principal à esquerda; patterns dos filhos separados por vírgula à direita. Use * no principal; os filhos podem usar:';
	@override String get parentPlaceholder => 'Pattern principal';
	@override String get childrenPlaceholder => 'Arquivos aninhados';
	@override String get remove => 'Remover pattern';
}

// Path: settings.page.general
class _Translations$settings$page$general$pt_BR extends Translations$settings$page$general$en {
	_Translations$settings$page$general$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get sectionEditor => 'Editor';
	@override String get editorEngineTitle => 'Motor';
	@override String get editorEngineCockpit => 'Cockpit (padrão)';
	@override String get editorEngineNeovim => 'Neovim';
	@override String get neovimChecking => 'Procurando o Neovim…';
	@override String get neovimNotFound => 'O Neovim não foi encontrado na PATH do seu shell.';
	@override String get neovimRefresh => 'Verificar novamente';
	@override String get wordWrapTitle => 'Quebra de linha';
	@override String get wordWrapDesc => 'Quebra as linhas longas na largura do painel. Alt+Z (⌥Z no macOS) alterna pelo editor.';
	@override late final _Translations$settings$page$general$wordWrap$pt_BR wordWrap = _Translations$settings$page$general$wordWrap$pt_BR._(_root);
	@override String get showCockpitTitle => 'Mostrar terminal do Cockpit';
	@override String get showCockpitDesc => 'Mantém um workspace sem pasta, só de terminal, fixado no topo da barra lateral. Desligar fecha seus terminais.';
	@override String get launchAtStartupTitle => 'Iniciar ao ligar';
	@override String get launchAtStartupDesc => 'Inicia o Cockpit automaticamente quando você faz login no computador.';
	@override String get sectionUpdates => 'Atualizações';
	@override String get checkUpdatesTitle => 'Verificar atualizações';
	@override String get checkUpdatesDesc => 'Com que frequência o Cockpit deve procurar novas versões.';
	@override late final _Translations$settings$page$general$updateFrequency$pt_BR updateFrequency = _Translations$settings$page$general$updateFrequency$pt_BR._(_root);
	@override String get developerModeTitle => 'Modo desenvolvedor';
	@override String get developerModeDesc => 'Registra os erros e avisos do próprio Cockpit numa base separada da Telemetria (chip “Cockpit”) e liga as métricas de performance. Só serve a quem mantém o app.';
}

// Path: settings.page.diagnostics
class _Translations$settings$page$diagnostics$pt_BR extends Translations$settings$page$diagnostics$en {
	_Translations$settings$page$diagnostics$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get sectionTitle => 'Diagnóstico';
	@override String get logFileTitle => 'Arquivo de log';
	@override String logFileDesc({required Object days, required Object path}) => 'Erros e eventos de inicialização são registrados aqui, mantidos por ${days} dias.\n${path}';
	@override String get unavailable => 'indisponível';
	@override String get reveal => 'Revelar';
	@override String get reportTitle => 'Reportar um problema';
	@override String get reportDesc => 'Abre uma issue pré-preenchida com sua versão, SO e log recente. Nada é enviado automaticamente — você revisa antes.';
	@override String get reportButton => 'Reportar…';
	@override String get reportDialogTitle => 'Relatório de problema';
	@override String get reportDialogError => 'Reportado manualmente pelas Configurações.';
	@override String get reportDialogDescription => 'Descreva o que deu errado na issue. O log recente está incluído abaixo e em "Copiar detalhes".';
}

// Path: settings.page.storage
class _Translations$settings$page$storage$pt_BR extends Translations$settings$page$storage$en {
	_Translations$settings$page$storage$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get sectionTitle => 'Armazenamento';
	@override String get locationTitle => 'Local de armazenamento';
	@override String locationDesc({required Object root}) => 'O Cockpit guarda seus projetos, layouts e configurações aqui. Aponte para uma pasta sincronizada para fazer backup.\n${root}';
	@override String get useDefault => 'Usar padrão';
	@override String get working => 'Trabalhando…';
	@override String get change => 'Alterar…';
	@override String get resetTitle => 'Redefinir o Cockpit';
	@override String get resetDesc => 'Exclui todos os dados locais — projetos, layouts, configurações e histórico do terminal — e volta ao local padrão.';
	@override String get resetButton => 'Redefinir…';
	@override String get resetConfirm => 'Redefinir';
	@override String get resetDialogTitle => 'Redefinir o Cockpit?';
	@override String get resetDialogContent => 'Isso exclui permanentemente todos os dados locais do Cockpit — projetos, layouts, configurações e histórico do terminal. Isso não pode ser desfeito. O Cockpit será fechado para você começar do zero.';
	@override String get restartRequiredTitle => 'Reinicialização necessária';
	@override String restartChangeFolderMessage({required Object path}) => 'O Cockpit usará esta pasta a partir da próxima abertura:\n${path}';
	@override String get restartUseDefaultMessage => 'O Cockpit usará o local padrão do sistema a partir da próxima abertura. Seus dados na pasta personalizada permanecem intactos.';
	@override String get restartResetMessage => 'Todos os dados do Cockpit foram apagados. Reinicie para começar do zero.';
	@override String get later => 'Mais tarde';
	@override String get quitCockpit => 'Sair do Cockpit';
	@override String get chooseFolderDialogTitle => 'Escolha uma pasta para os dados do Cockpit';
}

// Path: settings.page.terminal
class _Translations$settings$page$terminal$pt_BR extends Translations$settings$page$terminal$en {
	_Translations$settings$page$terminal$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get sectionDefaultTerminal => 'Terminal padrão';
	@override String get engineTitle => 'Motor';
	@override String get engineDesc => 'Usado por novas abas de terminal e buffers de saída de tasks. Abas abertas mantêm o motor atual.';
	@override String get shellTitle => 'Shell';
	@override String get shellDesc => 'Qual shell novas abas de terminal abrem. A seta ao lado do + ainda abre qualquer outro, só para aquela aba.';
	@override String get noWslMessage => 'Nenhuma distro WSL encontrada. Instale uma (wsl.exe --install) e reinicie o Cockpit para vê-la listada aqui.';
	@override String get sectionBehavior => 'Comportamento';
	@override String get closeOnExitTitle => 'Fechar a aba quando o shell encerrar';
	@override String get closeOnExitDesc => 'Quando um shell termina sozinho (exit, Ctrl-D), fecha a aba em vez de deixar um terminal morto.';
}

// Path: settings.page.appearance
class _Translations$settings$page$appearance$pt_BR extends Translations$settings$page$appearance$en {
	_Translations$settings$page$appearance$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get sectionTheme => 'Tema';
	@override String get themeTitle => 'Tema';
	@override String get themeDesc => 'Cores do app, realce de código e paleta do terminal.';
	@override String get modeTitle => 'Modo';
	@override String get modeDesc => 'Qual variante do tema usar.';
	@override String modeOnlyDark({required Object theme}) => '"${theme}" só traz a variante escura, então isto não tem efeito.';
	@override String modeOnlyLight({required Object theme}) => '"${theme}" só traz a variante clara, então isto não tem efeito.';
	@override String get themeFileTitle => 'Arquivo de tema';
	@override String get themeFileDesc => 'Importe um tema de um arquivo JSON, ou exporte o tema ativo.';
	@override String get previewCode => 'Código';
	@override String get previewTerminal => 'Terminal';
	@override String get themeSystem => 'Sistema';
	@override String get themeLight => 'Claro';
	@override String get themeDark => 'Escuro';
	@override String get sectionFonts => 'Fontes';
	@override String get interfaceFontTitle => 'Fonte da interface';
	@override String get interfaceFontDesc => 'Usada em todo o aplicativo. Vazio = padrão do sistema.';
	@override String get interfaceSizeTitle => 'Tamanho da interface';
	@override String get codeFontTitle => 'Fonte do código';
	@override String get codeFontDesc => 'Código e diffs. Vazio = padrão do sistema.';
	@override String get codeSizeTitle => 'Tamanho do código';
	@override String get terminalFontTitle => 'Fonte do terminal';
	@override String get terminalFontDesc => 'Só o terminal. Vazio = padrão do sistema.';
	@override String get terminalSizeTitle => 'Tamanho do terminal';
	@override String get terminalSizeDesc => 'Desligado = segue o tamanho do código.';
	@override String get terminalSizeInherit => 'Seguir o código';
	@override String get terminalWeightTitle => 'Peso do terminal';
	@override String get terminalWeightDesc => 'Telas de baixa densidade engrossam os traços. O automático afina só nelas e não mexe no Retina.';
	@override String get terminalWeightAuto => 'Automático (pela tela)';
	@override String get terminalWeightLight => 'Fino';
	@override String get terminalWeightNormal => 'Normal';
	@override String get terminalWeightMedium => 'Médio';
	@override String get terminalWeightSemiBold => 'Seminegrito';
	@override String get sectionConversation => 'Conversa';
	@override String get pinUserMessageTitle => 'Fixar mensagem do usuário';
	@override String get pinUserMessageDesc => 'A pergunta fica fixa no topo enquanto a resposta rola.';
	@override String get importTheme => 'Importar…';
	@override String get exportTheme => 'Exportar…';
	@override String get deleteTheme => 'Remover';
	@override String get importThemeDialog => 'Escolha um arquivo de tema';
	@override String get exportThemeDialog => 'Salvar tema como';
	@override String themeImported({required Object name}) => 'Tema "${name}" importado.';
	@override String get themeExported => 'Tema salvo.';
	@override String get themeDeleted => 'Tema removido.';
	@override String get fontPickerTitle => 'Escolher uma fonte';
	@override String get fontPickerSearch => 'Buscar fontes';
	@override String get fontPickerEmpty => 'Nenhuma fonte correspondente nesta máquina.';
	@override String get fontPickerBundled => 'inclusa';
	@override String get fontPickerCustom => 'Não está na lista? Digite o nome exato da família.';
	@override String get fontPickerCustomHint => 'Nome da família';
	@override String get fontPickerUse => 'Usar';
	@override String get fontPickerDefault => 'Padrão';
	@override String get fontMissing => 'Não encontrada nesta máquina — usando o fallback.';
	@override String get sectionLayout => 'Layout';
	@override String get swapPanelsTitle => 'Inverter panes';
	@override String get swapPanelsDesc => 'Coloca os workspaces à direita e arquivos, busca, git e banco à esquerda.';
}

// Path: settings.page.notifications
class _Translations$settings$page$notifications$pt_BR extends Translations$settings$page$notifications$en {
	_Translations$settings$page$notifications$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get sectionTitle => 'Notificações';
	@override String get enableTitle => 'Ativar notificações';
	@override String get enableDesc => 'Avisar quando um agente terminar uma resposta e a janela não estiver em foco.';
	@override String get systemPermissionTitle => 'Permissão do sistema';
	@override String get grantedDesc => 'O Cockpit tem permissão para enviar notificações.';
	@override String get notGrantedDesc => 'O macOS ainda não concedeu acesso a notificações.';
	@override String get granted => 'Concedido';
	@override String get requestPermission => 'Solicitar permissão';
	@override String get soundsTitle => 'Sons';
	@override String get soundVolumeTitle => 'Volume';
	@override String get soundTurnDone => 'Turno concluído';
	@override String get soundTurnDoneDesc => 'Um agente terminou o turno.';
	@override String get soundActionRequired => 'Ação necessária';
	@override String get soundActionRequiredDesc => 'Um agente está esperando sua aprovação ou resposta.';
	@override String get soundDefault => 'Padrão';
	@override String soundCustom({required Object name}) => 'Personalizado: ${name}';
	@override String get soundChooseFile => 'Escolher arquivo';
	@override String get soundReset => 'Voltar ao padrão';
	@override String get soundOnActiveTab => 'Tocar também com a aba ativa';
	@override String get soundPreview => 'Ouvir';
}

// Path: settings.page.shortcuts
class _Translations$settings$page$shortcuts$pt_BR extends Translations$settings$page$shortcuts$en {
	_Translations$settings$page$shortcuts$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get notCustomizable => 'Os atalhos de teclado ainda não são personalizáveis.';
}

// Path: settings.page.languages
class _Translations$settings$page$languages$pt_BR extends Translations$settings$page$languages$en {
	_Translations$settings$page$languages$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get sectionFormatting => 'FORMATAÇÃO';
	@override String get formatOnSaveTitle => 'Formatar ao salvar';
	@override String get formatOnSaveDesc => 'Formata o arquivo automaticamente ao salvar (⌘S).';
	@override String get sectionLanguageServers => 'SERVIDORES DE LINGUAGEM';
	@override String get footerNote => 'Erros e formatação usam o language server de cada linguagem. O Cockpit não instala servidores — ele usa o que já está na sua máquina. ● responde · ○ não encontrado ou comando inválido (instale o servidor ou ajuste o comando).';
	@override String get serverCommandLabel => 'Comando do language server';
	@override String get formatterCommandLabel => 'Comando do formatador (opcional)';
	@override String get formatterHint => 'Formatador externo com o placeholder %FILE%. Tem prioridade sobre o formatador do LSP quando definido.';
	@override String get resetToDefault => 'Redefinir para o padrão';
	@override String get saveAndRestart => 'Salvar e reiniciar';
	@override String get statusResponds => 'Servidor responde';
	@override String get statusNotFound => 'Servidor não encontrado ou comando inválido';
}

// Path: settings.page.automations
class _Translations$settings$page$automations$pt_BR extends Translations$settings$page$automations$en {
	_Translations$settings$page$automations$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get sectionCommitMessages => 'Mensagens de commit';
	@override String get harness => 'Harness';
	@override String get harnessDiscovering => 'Procurando harnesses de linha de comando instalados…';
	@override String get harnessNoneFound => 'Nenhum harness compatível foi encontrado no PATH.';
	@override String harnessConfiguredUnavailable({required Object harness}) => '${harness} está configurado, mas indisponível.';
	@override String get harnessChoose => 'Escolha a CLI usada para gerar mensagens de commit.';
	@override String get harnessRefresh => 'Atualizar harnesses instalados';
	@override String get notConfigured => 'Não configurado';
	@override String get model => 'Modelo';
	@override String get modelUnavailable => 'A lista de modelos fica indisponível até o harness ser encontrado.';
	@override String get modelCliOnly => 'Este harness usa o modelo padrão da própria CLI.';
	@override String get modelCliDefault => 'Padrão da CLI';
	@override String get modelAuto => 'Auto';
	@override String modelSearch({required Object count}) => 'Buscar entre ${count} modelos…';
	@override String get modelAutoRouted => 'Este harness escolhe o modelo automaticamente.';
	@override String get modelAccountOnly => 'Só aparecem os modelos liberados na sua conta.';
	@override String get generateFromSourceControl => 'Gerar pelo Controle de Versão';
	@override String get generateFromSourceControlDescription => 'O Cockpit envia apenas o diff selecionado e os assuntos dos commits recentes. Padrões comuns de credenciais e arquivos sensíveis são redigidos antes de o harness rodar.';
	@override String get discoveryFailed => 'Não foi possível descobrir os harnesses de automação instalados.';
	@override String staleModel({required Object model, required Object harness}) => 'O modelo "${model}" não está mais disponível para ${harness}. Usando o padrão da CLI; escolha outro modelo em Configurações se precisar.';
	@override String get recommendedSuffix => 'Recomendado';
}

// Path: settings.page.general.wordWrap
class _Translations$settings$page$general$wordWrap$pt_BR extends Translations$settings$page$general$wordWrap$en {
	_Translations$settings$page$general$wordWrap$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get byLanguage => 'Markdown e texto';
	@override String get always => 'Todos os arquivos';
	@override String get off => 'Desligada';
}

// Path: settings.page.general.updateFrequency
class _Translations$settings$page$general$updateFrequency$pt_BR extends Translations$settings$page$general$updateFrequency$en {
	_Translations$settings$page$general$updateFrequency$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get daily => 'Diariamente';
	@override String get weekly => 'Semanalmente';
	@override String get monthly => 'Mensalmente';
	@override String get never => 'Nunca';
}

/// The flat map containing all translations for locale <pt-BR>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsPtBr {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'core.clipboard.writeFailed' => 'Não foi possível copiar para a área de transferência. Tente novamente.',
			'core.bootstrapError.title' => 'Falha ao inicializar o Cockpit',
			'core.bootstrapError.retry' => 'Tentar novamente',
			'core.macosNotifications.title' => 'Ativar notificações no macOS',
			'core.macosNotifications.intro' => 'As notificações estão desativadas nas configurações do sistema. Siga os passos abaixo para ativá-las:',
			'core.macosNotifications.step1' => 'Abra as Configurações do Sistema no seu Mac.',
			'core.macosNotifications.step2' => 'Acesse a seção Notificações na barra lateral esquerda.',
			'core.macosNotifications.step3' => 'Encontre e selecione o aplicativo Cockpit na lista.',
			'core.macosNotifications.step4' => 'Ative a opção Permitir Notificações.',
			'core.macosNotifications.tip' => 'Dica: se o aplicativo não aparecer na lista, feche e reabra-o para acionar seu registro no sistema.',
			'core.macosNotifications.gotIt' => 'Entendi',
			'core.appErrorView.renderFailed' => 'Esta parte do aplicativo falhou ao renderizar',
			'core.appErrorView.details' => 'Detalhes',
			'core.appErrorView.renderErrorTitle' => 'Erro de renderização',
			'core.errorReportDialog.defaultDescription' => 'Algo deu errado. Os detalhes abaixo foram salvos no log — você pode reportá-los para que isso seja corrigido.',
			'core.errorReportDialog.copyDetails' => 'Copiar detalhes',
			'core.errorReportDialog.reportIssue' => 'Reportar problema',
			'core.windowControls.minimize' => 'Minimizar',
			'core.windowControls.maximize' => 'Maximizar',
			'core.windowControls.close' => 'Fechar',
			'core.crash.title' => 'Encerramento inesperado',
			'core.crash.bannerTitle' => 'O Cockpit fechou inesperadamente',
			'core.crash.report' => 'Reportar',
			'core.crash.dismiss' => 'Dispensar',
			'core.crash.crashMessage' => ({required Object version}) => 'A sessão anterior (versão ${version}) terminou sem encerrar corretamente. Quer reportar? O log vai junto e você pode revisar tudo antes de enviar.',
			'core.crash.crashError' => ({required Object startedAt, required Object pid}) => 'A sessão iniciada em ${startedAt} (pid ${pid}) terminou sem encerramento limpo.',
			'core.crash.crashDescription' => 'Nenhum erro foi capturado: o app foi encerrado pelo sistema. O log abaixo é dessa sessão e é a parte mais útil.',
			'core.menu.settings' => 'Configurações…',
			'core.menu.checkForUpdates' => 'Verificar Atualizações…',
			'core.menu.file' => 'Arquivo',
			'core.menu.newTerminal' => 'Novo Terminal',
			'core.menu.newFile' => 'Novo Arquivo',
			'core.menu.openWorkspace' => 'Abrir Workspace',
			'core.menu.goToFile' => 'Ir para Arquivo…',
			'core.menu.save' => 'Salvar',
			'core.menu.discard' => 'Descartar',
			'core.menu.format' => 'Formatar',
			'core.menu.view' => 'Exibir',
			'core.menu.toggleWorkspacePanel' => 'Alternar Painel de Workspaces',
			'core.menu.toggleFiles' => 'Alternar Arquivos',
			'core.menu.splitRight' => 'Dividir à Direita',
			'core.menu.splitDown' => 'Dividir Abaixo',
			'core.menu.focusPane' => 'Focar Painel',
			'core.menu.focusLeft' => 'Esquerda  (⌘⌥←)',
			'core.menu.focusRight' => 'Direita  (⌘⌥→)',
			'core.menu.focusUp' => 'Acima  (⌘⌥↑)',
			'core.menu.focusDown' => 'Abaixo  (⌘⌥↓)',
			'core.menu.selectTab' => 'Selecionar Aba',
			'core.menu.tabN' => ({required Object n}) => 'Aba ${n}',
			'core.menu.lastTab' => 'Última Aba',
			'core.menu.previousWorkspace' => 'Workspace Anterior',
			'core.menu.nextWorkspace' => 'Próximo Workspace',
			'core.menu.toggleWordWrap' => 'Alternar Quebra de Linha',
			'core.menu.zoomIn' => 'Aumentar Zoom',
			'core.menu.zoomOut' => 'Diminuir Zoom',
			'core.menu.actualSize' => 'Tamanho Real',
			'core.menu.window' => 'Janela',
			'core.menu.quit' => 'Sair',
			'core.menu.minimize' => 'Minimizar',
			'core.menu.zoom' => 'Zoom',
			'common.cancel' => 'Cancelar',
			'common.confirm' => 'Confirmar',
			'common.create' => 'Criar',
			'common.gotIt' => 'Entendi',
			'common.save' => 'Salvar',
			'common.close' => 'Fechar',
			'common.delete' => 'Excluir',
			'common.done' => 'Concluído',
			'common.add' => 'Adicionar',
			'common.test' => 'Testar',
			'common.ok' => 'OK',
			'common.loading' => 'Carregando…',
			'common.checking' => 'Verificando…',
			'common.remove' => 'Remover',
			'common.restart' => 'Reiniciar',
			'common.settings' => 'Configurações',
			'common.send' => 'Enviar',
			'common.open' => 'Abrir',
			'common.dismiss' => 'Dispensar',
			'common.report' => 'Reportar',
			'common.copyCode' => 'Copiar código',
			'common.search' => 'Buscar',
			'common.noResults' => 'Nenhum resultado',
			'cockpit.confirmDialog.unsavedChangesTitle' => 'Alterações não salvas',
			'cockpit.confirmDialog.unsavedChangesMessage' => ({required Object fileName}) => '“${fileName}” tem alterações não salvas. Salvar antes de fechar?',
			'cockpit.confirmDialog.dontSave' => 'Não salvar',
			'cockpit.confirmDialog.saveAndClose' => 'Salvar e fechar',
			'cockpit.neovim.unavailable' => 'O Neovim não está disponível. Abrindo no Cockpit.',
			'cockpit.neovim.openFailed' => 'Não foi possível acessar o Neovim. Abrindo no Cockpit.',
			'cockpit.neovim.unsavedTitle' => 'Buffers não salvos no Neovim',
			'cockpit.neovim.unsavedMessage' => 'O Neovim tem buffers modificados. Fechar a aba e descartar essas alterações?',
			'cockpit.neovim.closeAnyway' => 'Fechar mesmo assim',
			'cockpit.worktreeCreateDialog.forkTitle' => 'Fork da worktree',
			'cockpit.worktreeCreateDialog.createTitle' => 'Criar worktree',
			'cockpit.worktreeCreateDialog.forkSubtitle' => ({required Object root}) => 'Nova worktree ramificada a partir de ${root}.',
			'cockpit.worktreeCreateDialog.createSubtitle' => ({required Object root}) => 'Nova feature em ${root} — novo branch a partir do HEAD atual.',
			'cockpit.worktreeCreateDialog.namePlaceholder' => 'feat/minha-feature',
			'cockpit.worktreeCreateDialog.errorWhitespace' => 'Sem espaços no nome.',
			'cockpit.worktreeCreateDialog.errorInvalidChar' => 'Caractere inválido para nome de branch.',
			'cockpit.worktreeCreateDialog.errorInvalidSequence' => 'Sequência inválida (ex.: "..", "//", começar/terminar com "/").',
			'cockpit.worktreeCreateDialog.errorReserved' => 'Posição reservada (não comece com "-"/"." nem termine com ".lock").',
			'cockpit.worktreeCreateDialog.errorDuplicateBranch' => 'Já existe um branch com esse nome.',
			'cockpit.worktreeCreateDialog.errorDuplicateWorktree' => 'Já existe uma worktree com esse nome.',
			'cockpit.worktreeCreateDialog.errorBranchHierarchyConflict' => ({required Object target, required Object existing}) => 'Não é possível criar o branch \'${target}\' porque ele conflita com o branch \'${existing}\' já existente.',
			'cockpit.worktreeCreateDialog.errorBranchHierarchicalConflictGeneral' => 'Já existe um branch com uma hierarquia conflitante.',
			'cockpit.worktreeCreateDialog.fork' => 'Fork',
			'cockpit.worktreeCreateDialog.postCheckoutHint' => 'Este repositório tem um hook post-checkout.',
			'cockpit.worktreeCreateDialog.running' => 'Executando…',
			'cockpit.worktreeCreateDialog.advancedSettings' => 'Configurações Avançadas',
			'cockpit.worktreeCreateDialog.copyIgnored' => 'Copiar arquivos ignorados (.gitignore)',
			'cockpit.worktreeCreateDialog.copyIgnoredDesc' => 'Copia arquivos ignorados pelo .gitignore (ex: .env, chaves locais) para a nova pasta.',
			'cockpit.worktreeCreateDialog.copyUntracked' => 'Copiar arquivos não rastreados',
			'cockpit.worktreeCreateDialog.copyUntrackedDesc' => 'Copia arquivos novos ou modificados que ainda não foram adicionados ao stage.',
			'cockpit.worktreeCreateDialog.baseBranch' => 'Branch base',
			'cockpit.worktreeCreateDialog.baseBranchDesc' => 'O branch de onde a nova worktree e branch serão ramificados.',
			'cockpit.worktreeCreateDialog.fetchRemote' => 'Sincronizar branch remota (fetch)',
			'cockpit.worktreeCreateDialog.fetchRemoteDesc' => 'Roda git fetch para garantir que a branch base esteja confirmada antes de criar a worktree.',
			'cockpit.worktreeCreateDialog.searchBranch' => 'Buscar branch...',
			'cockpit.worktreeCreateDialog.back' => 'Voltar',
			'cockpit.branchSwitchDialog.title' => ({required Object label}) => 'Trocar branch — ${label}',
			'cockpit.branchSwitchDialog.subtitle' => ({required Object current}) => 'Branch atual: ${current}',
			'cockpit.branchSwitchDialog.search' => 'Buscar branches...',
			'cockpit.branchSwitchDialog.local' => 'Branches locais',
			'cockpit.branchSwitchDialog.remote' => 'Branches remotas',
			'cockpit.branchSwitchDialog.switchAction' => 'Trocar',
			'cockpit.branchSwitchDialog.empty' => 'Nenhuma branch encontrada.',
			'cockpit.branchSwitchDialog.current' => 'atual',
			'cockpit.commitMessageDialog.commitTitle' => 'Commit',
			'cockpit.commitMessageDialog.stageAndCommitTitle' => 'Stage e Commit',
			'cockpit.commitMessageDialog.scopeNote' => ({required Object fileName}) => 'Commit apenas de "${fileName}".',
			'cockpit.commitMessageDialog.placeholder' => 'fix: resumo curto da mudança',
			'cockpit.commitMessageDialog.errorEmptySubject' => 'A primeira linha (assunto) não pode ficar vazia.',
			'cockpit.commitMessageDialog.errorTooShort' => ({required Object min}) => 'Assunto muito curto (mín. ${min} caracteres).',
			'cockpit.commitMessageDialog.errorTooLong' => ({required Object max}) => 'Assunto muito longo (máx. ${max} caracteres).',
			'cockpit.commitMessageDialog.errorTrailingPeriod' => 'O assunto não deve terminar com ponto.',
			'cockpit.commitMessageDialog.errorControlChars' => 'O assunto contém caracteres de controle.',
			'cockpit.commitMessageDialog.errorBlankSecondLine' => 'Deixe a segunda linha em branco (separador entre assunto e corpo do git).',
			'cockpit.commitMessageDialog.generate' => 'Gerar mensagem de commit',
			'cockpit.commitMessageDialog.generateWith' => ({required Object harness}) => 'Gerar com ${harness}',
			'cockpit.commitMessageDialog.generating' => 'Gerando…',
			'cockpit.commitMessageDialog.cancelGeneration' => 'Cancelar geração',
			'cockpit.tasksPanel.reloadTasksTooltip' => 'Recarregar tasks',
			'cockpit.tasksPanel.restartTooltip' => 'Reiniciar',
			'cockpit.tasksPanel.stopTooltip' => 'Parar',
			'cockpit.tasksPanel.runTooltip' => 'Executar',
			'cockpit.tasksPanel.sendsKeyTooltip' => ({required Object label, required Object key}) => '${label} (envia \'${key}\')',
			'cockpit.tasksPanel.startingTooltip' => 'Iniciando…',
			'cockpit.tasksPanel.stoppingTooltip' => 'Parando…',
			'cockpit.tasksPanel.switchProfileTooltip' => 'Trocar perfil',
			'cockpit.tasksPanel.moreKeysTooltip' => 'Mais teclas',
			'cockpit.tasksPanel.sectionTasks' => 'TAREFAS',
			'cockpit.tasksPanel.noTasks' => 'Nenhuma tarefa detectada neste projeto.',
			'cockpit.tasksPanel.createTasksJson' => 'Criar tasks.json',
			'cockpit.tasksPanel.importWorkspaceTasks' => 'Importar do workspace',
			'cockpit.tasksPanel.importingTasks' => 'Importando tasks…',
			'cockpit.tasksPanel.importSourceMissing' => 'O workspace de origem não possui um arquivo de tasks.',
			'cockpit.tasksPanel.importFailed' => 'Não foi possível importar as tasks. Tente novamente.',
			'cockpit.tasksPanel.copy' => 'Copiar',
			'cockpit.tasksPanel.copyAll' => 'Copiar tudo',
			'cockpit.tasksPanel.clearConsole' => 'Limpar console',
			'cockpit.tasksPanel.generateComposeTasks' => 'Gerar tasks do Compose',
			'cockpit.tasksPanel.selectComposeEngine' => 'Escolha uma engine Compose',
			'cockpit.tasksPanel.noComposeEngine' => 'Docker Compose ou Podman Compose não foi encontrado.',
			'cockpit.tasksPanel.invalidComposeFile' => 'O arquivo ativo não é um Compose válido com services.',
			'cockpit.tasksPanel.invalidTasksJson' => 'tasks.json é inválido. Nenhuma alteração foi gravada.',
			'cockpit.tasksPanel.composeConflicts' => ({required Object labels}) => 'Tasks não Compose com rótulos conflitantes foram mantidas: ${labels}',
			'cockpit.tasksPanel.deviceTooltip' => ({required Object name}) => 'Executar em ${name}',
			'cockpit.tasksPanel.deviceUnavailableTooltip' => ({required Object name}) => '${name} não está disponível',
			'cockpit.tasksPanel.noDevicesTooltip' => 'Nenhum dispositivo compatível',
			'cockpit.tasksPanel.noDevicesMenu' => 'Nenhum dispositivo compatível',
			'cockpit.tasksPanel.lookingForDevices' => 'Procurando dispositivos…',
			'cockpit.tasksPanel.deviceDiscoveryFailed' => 'Não foi possível listar os dispositivos. A execução continua disponível; abra este menu para tentar novamente.',
			'cockpit.tasksPanel.openDevTools' => 'Abrir DevTools',
			'cockpit.cockpitPage.chooseProjectFolderDialogTitle' => 'Escolha a pasta do projeto',
			'cockpit.cockpitPage.chooseWorkspaceFolderDialogTitle' => 'Escolha a pasta do workspace',
			'cockpit.cockpitPage.workspaceRenamedTitle' => 'Workspace renomeado',
			'cockpit.cockpitPage.workspaceRenamedMessage' => ({required Object name}) => 'O novo nome "${name}" só será enviado aos agentes após reiniciar o workspace ou o aplicativo.',
			'cockpit.cockpitPage.syncTitle' => ({required Object label}) => 'Sync — ${label}',
			'cockpit.cockpitPage.pullTitle' => ({required Object label}) => 'Pull — ${label}',
			'cockpit.cockpitPage.pushTitle' => ({required Object label}) => 'Push — ${label}',
			'cockpit.cockpitPage.switchBranchTitle' => ({required Object label}) => 'Trocar branch — ${label}',
			'cockpit.cockpitPage.updateFromParentTitle' => ({required Object name}) => 'Atualizar a partir do Pai — ${name}',
			'cockpit.cockpitPage.mergeToParentTitle' => ({required Object name}) => 'Merge para o Pai — ${name}',
			'cockpit.cockpitPage.worktreeMergedAndRemoved' => 'Worktree mesclada e removida.',
			'cockpit.cockpitPage.nothingWasChanged' => 'Nada foi alterado.',
			'cockpit.cockpitPage.newRealmTitle' => 'Novo realm',
			'cockpit.cockpitPage.closeWorkspaceTitle' => 'Fechar workspace',
			'cockpit.cockpitPage.closeWorkspaceMessage' => ({required Object name}) => 'Fechar "${name}"? Os agentes deste workspace serão encerrados. A pasta no disco é mantida.',
			'cockpit.cockpitPage.closeAction' => 'Fechar',
			'cockpit.cockpitPage.removeWorktreeTitle' => 'Remover worktree',
			'cockpit.cockpitPage.removeWorktreeMessage' => ({required Object name, required Object warn}) => 'Remover "${name}"? A pasta da worktree e o branch serão excluídos e os agentes deste fork serão encerrados.${warn}',
			'cockpit.cockpitPage.removeWorktreeWarning' => ({required Object name}) => '\n\nAviso: o branch "${name}" ainda não foi mesclado — removê-lo (git branch -D) descarta o trabalho não mesclado.',
			'cockpit.cockpitPage.failedToRemoveWorktreeTitle' => 'Falha ao remover a worktree',
			'cockpit.cockpitPage.openLayoutTitle' => 'Abrir layout',
			'cockpit.cockpitPage.replaceLayoutTitle' => 'Substituir o layout atual?',
			'cockpit.cockpitPage.replaceLayoutMessage' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 aba será fechada, e ela tem um processo em execução.', other: '${n} abas serão fechadas, inclusive as com processos em execução.', ), 
			'cockpit.cockpitPage.replaceLayoutConfirm' => 'Substituir',
			'cockpit.cockpitPage.restartServerTooltip' => 'Reiniciar servidor',
			'cockpit.cockpitPage.noLspAvailable' => 'Nenhum LSP disponível',
			'cockpit.cockpitPage.lspRunning' => 'em execução',
			'cockpit.cockpitPage.lspStopped' => 'parado',
			'cockpit.welcomeView.title' => 'Bem-vindo ao Cockpit',
			'cockpit.welcomeView.subtitle' => 'Abra uma pasta ou conecte a um host remoto para começar.',
			'cockpit.welcomeView.createWorkspace' => 'Criar workspace',
			'cockpit.welcomeView.openLocalFolder' => 'Abrir pasta local',
			'cockpit.welcomeView.connectHost' => 'Conectar a um host',
			'cockpit.welcomeView.configureHost' => 'Configurar host',
			'cockpit.welcomeView.addWorkspace' => 'Adicionar workspace',
			'cockpit.paneView.closePaneTitle' => 'Fechar painel?',
			'cockpit.paneView.closePaneMessage' => ({required Object count}) => 'Isso fecha todas as ${count} aba(s) deste painel e encerra os agentes/terminais nele.',
			'cockpit.paneView.close' => 'Fechar',
			'cockpit.paneView.closeOtherTabs' => 'Fechar as outras',
			'cockpit.paneView.closeTabsToTheRight' => 'Fechar à direita',
			'cockpit.paneView.closeAllTabs' => 'Fechar todas',
			'cockpit.paneView.closeTabsTitle' => 'Fechar abas?',
			'cockpit.paneView.closeTabsMessage' => ({required Object count}) => 'Isso fecha ${count} aba(s) e encerra os agentes/terminais nelas.',
			'cockpit.paneView.allTabs' => 'Todas as abas',
			'cockpit.paneView.pinTab' => 'Fixar aba',
			'cockpit.paneView.openInNewWindow' => 'Abrir em nova janela',
			'cockpit.paneView.rename' => 'Renomear',
			'cockpit.paneView.openAsMarkdown' => 'Abrir como markdown',
			'cockpit.paneView.editInNeovim' => 'Editar com Neovim',
			'cockpit.paneView.openAsBoard' => 'Abrir como quadro',
			'cockpit.paneView.resetTitle' => 'Redefinir título',
			'cockpit.paneView.copyId' => 'Copiar Id',
			'cockpit.paneView.restartTab' => 'Reiniciar',
			'cockpit.paneView.newTab' => 'Nova aba',
			'cockpit.paneView.newTerminal' => 'Novo terminal…',
			'cockpit.paneView.splitRight' => 'Dividir à direita',
			'cockpit.paneView.splitDown' => 'Dividir abaixo',
			'cockpit.paneView.closePane' => 'Fechar painel',
			'cockpit.paneView.dropHereToMove' => 'Solte aqui para mover a aba',
			'cockpit.paneView.dockAsTab' => 'Encaixar como aba',
			'cockpit.paneView.openBrowser' => 'Abrir navegador',
			'cockpit.paneView.openTerminal' => 'Abrir terminal',
			'cockpit.paneView.openAsLayout' => 'Abrir como layout',
			'cockpit.paneView.openAsYaml' => 'Abrir como YAML',
			'cockpit.paneView.openAsPanel' => 'Abrir como painel',
			'cockpit.paneView.openAsHtml' => 'Abrir como HTML',
			'cockpit.paneView.openAsJson' => 'Abrir como JSON',
			'cockpit.paneView.openAsOrchestration' => 'Abrir como orquestração',
			'cockpit.fileTreePanel.viewDiff' => 'Ver Diff',
			'cockpit.fileTreePanel.commit' => 'Commit',
			'cockpit.fileTreePanel.stageAndCommit' => 'Stage e Commit',
			'cockpit.fileTreePanel.unstage' => 'Tirar do stage',
			'cockpit.fileTreePanel.stageChanges' => 'Colocar no stage',
			'cockpit.fileTreePanel.discardChanges' => 'Descartar alterações',
			'cockpit.fileTreePanel.enterCommitMessage' => 'Digite uma mensagem de commit.',
			'cockpit.fileTreePanel.commitUnavailable' => 'Commit indisponível para este workspace.',
			'cockpit.fileTreePanel.gitErrorTitle' => 'Erro do Git',
			'cockpit.fileTreePanel.deleteNewFileTitle' => 'Excluir arquivo novo?',
			'cockpit.fileTreePanel.discardChangesTitle' => 'Descartar alterações?',
			'cockpit.fileTreePanel.deleteNewFileMessage' => ({required Object name}) => '"${name}" é um arquivo novo e não pode ser restaurado. Excluir?',
			'cockpit.fileTreePanel.discardOneMessage' => ({required Object name}) => 'Descartar todas as alterações em "${name}"? Arquivos excluídos serão restaurados.',
			'cockpit.fileTreePanel.discard' => 'Descartar',
			'cockpit.fileTreePanel.deleteAllNewFilesTitle' => 'Excluir todos os arquivos novos?',
			'cockpit.fileTreePanel.allNewFilesMessage' => ({required Object count}) => 'Todos os ${count} arquivos são novos e serão excluídos. Isso não pode ser desfeito.',
			'cockpit.fileTreePanel.discardTrackedMessage' => ({required Object count, required Object extra}) => 'Descartar alterações em ${count} arquivo(s) rastreado(s)?${extra}',
			'cockpit.fileTreePanel.discardTrackedExtra' => ({required Object count}) => ' ${count} arquivo(s) novo(s) será(ão) mantido(s).',
			'cockpit.fileTreePanel.deleteAll' => 'Excluir tudo',
			'cockpit.fileTreePanel.deleteQuestionTitle' => 'Excluir?',
			'cockpit.fileTreePanel.moveToTrash' => ({required Object name}) => 'Mover “${name}” para a Lixeira?',
			'cockpit.fileTreePanel.permanentlyDelete' => ({required Object name}) => 'Excluir “${name}” permanentemente? Isso não pode ser desfeito.',
			'cockpit.fileTreePanel.couldNotDeleteTitle' => 'Não foi possível excluir',
			'cockpit.fileTreePanel.moveQuestionTitle' => 'Mover?',
			'cockpit.fileTreePanel.moveMessage' => ({required Object name, required Object dest}) => 'Mover “${name}” para “${dest}”?',
			'cockpit.fileTreePanel.moveAction' => 'Mover',
			'cockpit.fileTreePanel.couldNotMoveTitle' => 'Não foi possível mover',
			'cockpit.fileTreePanel.couldNotPasteTitle' => 'Não foi possível colar',
			'cockpit.fileTreePanel.filesTooltip' => 'Arquivos',
			'cockpit.fileTreePanel.searchTooltip' => 'Buscar',
			'cockpit.fileTreePanel.sourceControlTooltip' => 'Controle de versão',
			'cockpit.fileTreePanel.databaseTooltip' => 'Banco de dados',
			'cockpit.fileTreePanel.sectionFiles' => 'ARQUIVOS',
			'cockpit.fileTreePanel.newFile' => 'Novo arquivo',
			'cockpit.fileTreePanel.newFolder' => 'Nova pasta',
			'cockpit.fileTreePanel.refreshTooltip' => 'Atualizar',
			'cockpit.fileTreePanel.collapseAll' => 'Recolher todas as pastas',
			'cockpit.fileTreePanel.sectionSourceControl' => 'CONTROLE DE VERSÃO',
			'cockpit.fileTreePanel.viewAsList' => 'Ver como lista',
			'cockpit.fileTreePanel.viewAsTree' => 'Ver como árvore',
			'cockpit.fileTreePanel.noFolderMessage' => 'Nenhuma pasta — abra um workspace.',
			'cockpit.fileTreePanel.amend' => 'Amend',
			'cockpit.fileTreePanel.commitMessagePlaceholder' => 'Mensagem do commit',
			'cockpit.fileTreePanel.amendCommit' => 'Amend do commit',
			'cockpit.fileTreePanel.lastCommit' => 'último commit',
			'cockpit.fileTreePanel.openInFinder' => 'Abrir no Finder',
			'cockpit.fileTreePanel.openInExplorer' => 'Abrir no Explorer',
			'cockpit.fileTreePanel.openInFileManager' => 'Abrir no gerenciador de arquivos',
			'cockpit.fileTreePanel.open' => 'Abrir',
			'cockpit.fileTreePanel.openWith' => 'Aplicativo padrão',
			'cockpit.fileTreePanel.openInNewWindow' => 'Nova janela',
			'cockpit.fileTreePanel.openLayout' => 'Layout',
			'cockpit.fileTreePanel.showGitDiff' => 'Mostrar diff do git',
			'cockpit.fileTreePanel.createTerminal' => 'Terminal',
			'cockpit.fileTreePanel.rename' => 'Renomear',
			'cockpit.fileTreePanel.copy' => 'Copiar',
			'cockpit.fileTreePanel.cut' => 'Recortar',
			'cockpit.fileTreePanel.paste' => 'Colar',
			'cockpit.fileTreePanel.copyRelativePath' => 'Copiar caminho relativo',
			'cockpit.fileTreePanel.copyAbsolutePath' => 'Copiar caminho absoluto',
			'cockpit.fileTreePanel.renameFailed' => 'Falha ao renomear.',
			'cockpit.fileTreePanel.noChanges' => 'Nenhuma alteração.',
			'cockpit.fileTreePanel.stagedChangesHeader' => ({required Object count}) => 'ALTERAÇÕES EM STAGE (${count})',
			'cockpit.fileTreePanel.changesHeader' => ({required Object count}) => 'ALTERAÇÕES (${count})',
			'cockpit.fileTreePanel.discardAllChanges' => 'Descartar todas as alterações',
			'cockpit.fileTreePanel.unstageAllChanges' => 'Tirar tudo do stage',
			'cockpit.fileTreePanel.stageAllChanges' => 'Colocar tudo no stage',
			'cockpit.fileTreePanel.discardFolderChanges' => 'Descartar alterações da pasta',
			'cockpit.fileTreePanel.unstageFolderChanges' => 'Tirar pasta do stage',
			'cockpit.fileTreePanel.stageFolderChanges' => 'Colocar pasta no stage',
			'cockpit.fileTreePanel.generateCommitMessage' => 'Gerar mensagem de commit',
			'cockpit.fileTreePanel.generateWith' => ({required Object harness}) => 'Gerar com ${harness}',
			'cockpit.fileTreePanel.generateUnavailableWhileAmending' => 'Indisponível durante o amend de um commit',
			'cockpit.fileTreePanel.cancelGeneration' => 'Cancelar geração',
			'cockpit.fileTreePanel.changes' => 'Alteracoes',
			'cockpit.fileTreePanel.history' => 'Historico',
			'cockpit.fileTreePanel.historyRepository' => 'Repositorio',
			'cockpit.fileTreePanel.historyNoRepository' => 'Nenhum repositorio Git disponivel.',
			'cockpit.fileTreePanel.historyEmpty' => 'Nenhum commit encontrado.',
			'cockpit.fileTreePanel.historyLoadFailed' => 'Nao foi possivel carregar o historico Git.',
			'cockpit.fileTreePanel.historyUntitledCommit' => 'Commit sem titulo',
			'cockpit.fileTreePanel.historyNow' => 'agora',
			'cockpit.fileTreePanel.historyMinutesAgo' => ({required Object count}) => 'ha ${count} min',
			'cockpit.fileTreePanel.historyHoursAgo' => ({required Object count}) => 'ha ${count} h',
			'cockpit.fileTreePanel.historyYesterday' => 'ontem',
			'cockpit.fileTreePanel.historyDayAgo' => 'ha 1 dia',
			'cockpit.fileTreePanel.historyDaysAgo' => ({required Object count}) => 'ha ${count} dias',
			'cockpit.fileTreePanel.historyFiles' => 'Arquivos alterados',
			'cockpit.fileTreePanel.historyFilesEmpty' => 'Nenhum arquivo alterado.',
			'cockpit.fileTreePanel.historyFilesLoadFailed' => 'Nao foi possivel carregar os arquivos alterados.',
			'cockpit.fileTreePanel.diffEmptyTree' => 'Arvore vazia',
			'cockpit.fileTreePanel.diffOriginal' => ({required Object ref}) => 'Original ${ref}',
			'cockpit.fileTreePanel.diffModified' => ({required Object ref}) => 'Modificado ${ref}',
			'cockpit.fileTreePanel.diffWorkingTree' => 'Diretorio de trabalho',
			'cockpit.fileTreePanel.diffBinaryFile' => 'Arquivo binario - sem diff de texto.',
			'cockpit.fileTreePanel.diffNoChanges' => 'Sem alteracoes.',
			'cockpit.fileTreePanel.diffSideBySide' => 'Lado a lado',
			'cockpit.fileTreePanel.diffInline' => 'Inline',
			'cockpit.fileTreePanel.diffModifiedContent' => 'Conteúdo modificado',
			'cockpit.fileTreePanel.diffDeletedContent' => 'O arquivo modificado está vazio porque foi removido.',
			'cockpit.fileTreePanel.diffError' => ({required Object detail}) => 'Não foi possível ler o diff: ${detail}',
			'cockpit.fileTreePanel.galleryTooltip' => 'Galeria',
			'cockpit.fileTreePanel.sectionGallery' => 'GALERIA',
			'cockpit.fileTreePanel.importQuestionTitle' => 'Copiar aqui?',
			'cockpit.fileTreePanel.importMessage' => ({required Object count, required Object dest}) => 'Copiar ${count} itens para “${dest}”?',
			'cockpit.fileTreePanel.importAction' => 'Copiar',
			'cockpit.fileTreePanel.couldNotImportTitle' => 'Não foi possível copiar',
			'cockpit.fileTreePanel.fileManager' => 'Gerenciador de arquivos',
			'cockpit.fileTreePanel.solutionTooltip' => 'Solução',
			'cockpit.fileTreePanel.explorerTooltip' => 'Explorer',
			'cockpit.fileTreePanel.switchSolution' => 'Trocar solução',
			'cockpit.fileTreePanel.loadingSolution' => 'Carregando solução…',
			'cockpit.fileTreePanel.solutionLoadFailed' => 'Não foi possível ler a solução.',
			'cockpit.fileTreePanel.projectCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 projeto', other: '${n} projetos', ), 
			'cockpit.fileViewer.saveAs' => 'Salvar como',
			'cockpit.fileViewer.couldNotSave' => 'Não foi possível salvar',
			'cockpit.fileViewer.untitledDefaultName' => 'sem-titulo.txt',
			'cockpit.fileViewer.cantOpen' => 'Não é possível abrir este arquivo.',
			'cockpit.fileViewer.couldNotLoadImage' => 'Não foi possível carregar a imagem.',
			'cockpit.fileViewer.preview' => 'Pré-visualização',
			'cockpit.fileViewer.source' => 'Código-fonte',
			'cockpit.fileViewer.reload' => 'Recarregar',
			'cockpit.fileViewer.mermaidError' => 'Erro no diagrama',
			'cockpit.workspaceSettingsDialog.choosePhotoTitle' => 'Escolher foto do workspace',
			'cockpit.workspaceSettingsDialog.title' => 'Configurações do workspace',
			'cockpit.workspaceSettingsDialog.namePlaceholder' => 'Nome do workspace',
			'cockpit.workspaceSettingsDialog.addPhoto' => 'Adicionar foto',
			'cockpit.workspaceSettingsDialog.changePhoto' => 'Alterar foto',
			'cockpit.workspaceSettingsDialog.remove' => 'Remover',
			'cockpit.workspaceSettingsDialog.color' => 'Cor',
			'cockpit.workspaceSettingsDialog.host' => 'Host',
			'cockpit.workspaceSettingsDialog.folder' => 'Pasta',
			'cockpit.realmDialogs.namePlaceholder' => 'Nome do realm',
			'cockpit.realmDialogs.duplicateName' => 'Já existe um realm com esse nome.',
			'cockpit.realmDialogs.newRealmTitle' => 'Novo realm',
			'cockpit.realmDialogs.renameRealmTitle' => 'Renomear realm',
			'cockpit.realmDialogs.rename' => 'Renomear',
			'cockpit.realmDialogs.deleteRealmTitle' => 'Excluir realm',
			'cockpit.realmDialogs.deleteMessage' => ({required Object name, required Object suffix}) => 'Excluir "${name}"? Nenhum workspace é excluído — só a lista de pastas muda.${suffix}',
			'cockpit.realmDialogs.deleteSuffixOne' => ' O workspace dele irá para o Padrão.',
			'cockpit.realmDialogs.deleteSuffixMany' => ({required Object count}) => ' Os ${count} workspaces dele irão para o Padrão.',
			'cockpit.realmDialogs.manageRealmsTitle' => 'Gerenciar realms',
			'cockpit.realmDialogs.workspaceCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 workspace', other: '${n} workspaces', ), 
			'cockpit.dbRedisTable.deleteKeyTitle' => 'Excluir chave',
			'cockpit.dbRedisTable.deleteKeyMessage' => ({required Object key}) => 'Excluir "${key}" deste banco Redis?',
			'cockpit.dbRedisTable.refresh' => 'Atualizar',
			'cockpit.dbRedisTable.newKey' => 'Nova chave',
			'cockpit.dbRedisTable.columnKey' => 'CHAVE',
			'cockpit.dbRedisTable.columnValue' => 'VALOR',
			'cockpit.dbRedisTable.columnType' => 'TIPO',
			'cockpit.dbRedisTable.columnTtl' => 'TTL',
			'cockpit.dbRedisTable.keyCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 chave', other: '${n} chaves', ), 
			'cockpit.dbRedisTable.noKeys' => 'Nenhuma chave neste banco de dados.',
			'cockpit.dbRedisTable.noKeysMatch' => ({required Object pattern}) => 'Nenhuma chave corresponde a "${pattern}".',
			'cockpit.dbRedisTable.loadMore' => 'Carregar mais',
			'cockpit.dbRedisTable.loadingFullValue' => 'Carregando valor completo…',
			'cockpit.dbRedisTable.ttlMustBeNumber' => 'TTL deve ser um número de segundos.',
			'cockpit.dbRedisTable.addKey' => 'Adicionar chave',
			'cockpit.dbRedisTable.keyFieldHint' => 'chave',
			'cockpit.dbRedisTable.ttlFieldHint' => 'ttl (s, opcional)',
			'cockpit.dbRedisTable.valueFieldHint' => 'valor',
			'cockpit.dbRedisTable.searchHint' => 'Buscar — padrão, ex.: user:*',
			'cockpit.dbQueryView.saveQueryAs' => 'Salvar query como',
			'cockpit.dbQueryView.couldNotSave' => 'Não foi possível salvar',
			'cockpit.dbQueryView.selectDatabase' => 'Selecionar banco de dados',
			'cockpit.dbQueryView.noSqlConnections' => 'Nenhuma conexão SQL',
			'cockpit.dbQueryView.running' => 'Executando…',
			'cockpit.dbQueryView.runSelection' => 'Executar seleção',
			'cockpit.dbQueryView.run' => 'Executar',
			'cockpit.dbQueryView.pickDatabaseHint' => 'Escolha um banco de dados acima e depois Executar (⌘↵).',
			'cockpit.dbQueryView.runQueryHint' => 'Execute a query (⌘↵) para ver os resultados aqui.',
			'cockpit.dbQueryView.noRows' => 'Nenhuma linha.',
			'cockpit.dbQueryView.rowsAffected' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 linha afetada', other: '${n} linhas afetadas', ), 
			'cockpit.dbQueryView.rowsFooter' => ({required Object n}) => '${n} linhas',
			'cockpit.dbQueryView.truncatedSuffix' => ' · truncado (aumente -- limit)',
			'cockpit.dbQueryView.table' => 'Tabela',
			'cockpit.dbQueryView.json' => 'JSON',
			'cockpit.dbQueryView.unsaved' => 'não salvo',
			'cockpit.dbQueryView.saved' => 'salvo',
			'cockpit.dbQueryView.copied' => 'Copiado',
			'cockpit.dbQueryView.copy' => 'Copiar',
			'cockpit.httpView.copyCurl' => 'Copiar como cURL',
			'cockpit.httpView.saveRequestAs' => 'Salvar request como',
			'cockpit.httpView.couldNotSave' => 'Não foi possível salvar',
			'cockpit.httpView.run' => 'Executar',
			'cockpit.httpView.runAll' => 'Executar todos',
			'cockpit.httpView.expandToEdit' => 'Expandir para editar',
			'cockpit.httpView.noMatchingVariables' => 'Nenhuma variável encontrada',
			'cockpit.httpView.noScriptSuggestions' => 'Nenhuma sugestão para esta expressão',
			'cockpit.httpView.running' => 'Executando…',
			'cockpit.httpView.noEnvironment' => 'No Environment',
			'cockpit.httpView.overrideTemporary' => 'Temporária',
			'cockpit.httpView.overrideFile' => 'Arquivo HTTP',
			'cockpit.httpView.overrideEnvironment' => 'Ambiente',
			'cockpit.httpView.overrideGlobal' => 'Global',
			'cockpit.httpView.overrideRestore' => 'Restaurar',
			'cockpit.httpView.overrideApply' => 'Aplicar',
			'cockpit.httpView.overrideInvalidNumber' => 'Número inválido',
			'cockpit.httpView.overrideNonFiniteNumber' => 'Informe um número finito',
			'cockpit.httpView.overrideInvalidBoolean' => 'Use true ou false',
			'cockpit.httpView.overrideInvalidJson' => 'JSON inválido',
			'cockpit.httpView.unresolvedVariableNoEnvironment' => ({required Object name}) => 'Nenhum ambiente selecionado. Não foi possível resolver a variável \'${name}\'.',
			'cockpit.httpView.unresolvedVariableInEnvironment' => ({required Object name, required Object environment}) => 'A variável \'${name}\' não está definida no ambiente \'${environment}\'.',
			'cockpit.httpView.noRequests' => 'Nenhum request neste arquivo — escreva um, ex.: GET https://example.com',
			'cockpit.httpView.selectRequest' => 'Selecionar request',
			'cockpit.httpView.requestCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 request', other: '${n} requests', ), 
			'cockpit.httpView.runHint' => 'Execute este request para ver a resposta aqui.',
			'cockpit.httpView.emptyBody' => 'Corpo da resposta vazio.',
			'cockpit.httpView.response' => 'Resposta',
			'cockpit.httpView.copyResponse' => 'Copiar conteúdo',
			'cockpit.httpView.saveResponse' => 'Salvar resposta',
			'cockpit.httpView.clearResponse' => 'Limpar resposta',
			'cockpit.httpView.body' => 'JSON',
			'cockpit.httpView.headers' => 'Headers',
			'cockpit.httpView.raw' => 'Text',
			'cockpit.httpView.tests' => 'Testes',
			'cockpit.httpView.script' => 'Script',
			'cockpit.httpView.noTests' => 'Nenhum teste registrado.',
			'cockpit.httpView.noScriptOutput' => 'Nenhuma saída do script.',
			'cockpit.httpView.truncatedSuffix' => ' · truncado (resposta grande demais)',
			'cockpit.httpView.error.title' => 'Falha no request',
			'cockpit.httpView.error.noRequest' => 'Nenhum request encontrado na posição do cursor.',
			'cockpit.httpView.error.invalidUrl' => ({required Object url}) => 'URL inválida: ${url}',
			'cockpit.httpView.error.unresolvedVariable' => ({required Object name}) => 'A variável {{${name}}} não tem valor. Declare com @${name} = … neste arquivo.',
			'cockpit.httpView.error.bodyFileMissing' => ({required Object path}) => 'Arquivo de corpo não encontrado: ${path}',
			'cockpit.httpView.error.bodyFileUnreadable' => ({required Object path, required Object detail}) => 'Não foi possível ler o arquivo de corpo ${path}: ${detail}',
			'cockpit.httpView.error.connectionFailed' => ({required Object detail}) => 'Não foi possível alcançar o servidor: ${detail}',
			'cockpit.httpView.error.connectionFailedNoDetail' => 'Não foi possível alcançar o servidor.',
			'cockpit.httpView.error.timeout' => ({required Object seconds}) => 'O request estourou o tempo limite de ${seconds}s.',
			'cockpit.httpView.error.responseTooLarge' => ({required Object bytes}) => 'A resposta passou do limite de ${bytes} bytes.',
			'cockpit.kanbanView.filter' => 'Filtrar',
			'cockpit.kanbanView.filterTitlePlaceholder' => 'Buscar por título',
			'cockpit.kanbanView.filterLabels' => 'Marcadores',
			'cockpit.kanbanView.filterClear' => 'Limpar',
			'cockpit.kanbanView.filterDependencies' => 'Dependências',
			'cockpit.kanbanView.filterBlocked' => 'Bloqueado',
			'cockpit.kanbanView.filterReady' => 'Pronto',
			'cockpit.kanbanView.blockedBy' => 'Bloqueado por',
			'cockpit.kanbanView.addBlocker' => 'Adicionar card bloqueador',
			'cockpit.kanbanView.searchCards' => 'Buscar cards',
			'cockpit.kanbanView.unknownCard' => 'desconhecido',
			'cockpit.kanbanView.boardView' => 'Quadro',
			'cockpit.kanbanView.listView' => 'Lista',
			'cockpit.kanbanView.refresh' => 'Atualizar do disco',
			'cockpit.kanbanView.manageLabels' => 'Marcadores',
			'cockpit.kanbanView.labelsTitle' => 'Marcadores deste quadro',
			'cockpit.kanbanView.labelNamePlaceholder' => 'nome do marcador',
			'cockpit.kanbanView.labelUsage' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 card', other: '${n} cards', ), 
			'cockpit.kanbanView.deleteLabel' => 'Apagar marcador',
			'cockpit.kanbanView.newCard' => 'novo card',
			'cockpit.kanbanView.newCardTitle' => 'Novo card',
			'cockpit.kanbanView.newColumn' => 'Nova coluna',
			'cockpit.kanbanView.columnNameTitle' => 'Nome da coluna',
			'cockpit.kanbanView.dragColumn' => 'Arrastar coluna',
			'cockpit.kanbanView.columnOptions' => 'Opções da coluna',
			'cockpit.kanbanView.renameColumn' => 'Renomear coluna',
			'cockpit.kanbanView.moveColumnLeft' => 'Mover pra esquerda',
			'cockpit.kanbanView.moveColumnRight' => 'Mover pra direita',
			'cockpit.kanbanView.deleteColumn' => 'Apagar coluna',
			'cockpit.kanbanView.newCardHere' => 'Novo card aqui',
			'cockpit.kanbanView.duplicateCard' => 'Duplicar',
			'cockpit.kanbanView.cardLabels' => 'Marcadores',
			'cockpit.kanbanView.deleteCard' => 'Apagar card',
			'cockpit.kanbanView.advance' => 'Passar pra próxima coluna',
			'cockpit.kanbanView.advanceHold' => 'Mover para a próxima coluna (segurar: mover para a última)',
			'cockpit.kanbanView.advanceBack' => 'Voltar uma coluna',
			'cockpit.kanbanView.emptyColumn' => 'Sem cards',
			'cockpit.kanbanView.cardCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 card', other: '${n} cards', ), 
			'cockpit.kanbanView.notes' => 'Nota',
			'cockpit.kanbanView.notesPlaceholder' => 'Escreva uma nota',
			'cockpit.kanbanView.comments' => 'Comentários',
			_ => null,
		} ?? switch (path) {
			'cockpit.kanbanView.addComment' => 'Adicionar comentário',
			'cockpit.kanbanView.commentPlaceholder' => 'Escreva um comentário',
			'cockpit.kanbanView.noComments' => 'Nenhum comentário ainda',
			'cockpit.kanbanView.closeDetail' => 'Fechar',
			'cockpit.kanbanView.notABoard' => 'Este arquivo ainda não tem colunas ## — ele abre como markdown.',
			'cockpit.kanbanView.startBoard' => 'Começar um quadro',
			'cockpit.kanbanView.couldNotSave' => 'Não deu pra salvar o quadro',
			'cockpit.kanbanView.unrecognizedBlock' => 'Não reconhecido pelo parser — arrasta inteiro, sem edição inline.',
			'cockpit.kanbanView.deleteColumnDialog.title' => ({required Object name}) => 'Apagar “${name}”?',
			'cockpit.kanbanView.deleteColumnDialog.message' => ({required Object count}) => 'Esta coluna tem ${count}. Escolha o que acontece com eles.',
			'cockpit.kanbanView.deleteColumnDialog.moveCards' => 'Mover pra coluna anterior',
			'cockpit.kanbanView.deleteColumnDialog.deleteAll' => 'Apagar junto com a coluna',
			'cockpit.kanbanView.deleteColumnDialog.emptyMessage' => 'Esta coluna está vazia.',
			'cockpit.dbPanel.sectionDatabase' => 'BANCO DE DADOS',
			'cockpit.dbPanel.edit' => 'Editar…',
			'cockpit.dbPanel.copyName' => 'Copiar nome',
			'cockpit.dbPanel.newQuery' => 'Nova query',
			'cockpit.dbPanel.browseKeys' => 'Ver chaves',
			'cockpit.dbPanel.openCypher' => 'Abrir consulta Cypher',
			'cockpit.dbPanel.neo4jLabels' => 'Labels',
			'cockpit.dbPanel.neo4jRelationshipTypes' => 'Tipos de relacionamento',
			'cockpit.dbPanel.neo4jNoLabels' => 'Nenhum label.',
			'cockpit.dbPanel.neo4jNoRelationshipTypes' => 'Nenhum tipo de relacionamento.',
			'cockpit.dbPanel.neo4jLoading' => 'Carregando…',
			'cockpit.dbPanel.deleteConnectionTitle' => 'Excluir conexão',
			'cockpit.dbPanel.deleteConnectionMessage' => ({required Object name}) => 'Remover "${name}" deste workspace? Qualquer senha salva será descartada. Arquivos .dbq que fazem referência a ela não são afetados.',
			'cockpit.dbPanel.footer' => ({required Object n}) => '.cockpit/databases.json · ${n} conexões',
			'cockpit.dbPanel.footerOne' => '.cockpit/databases.json · 1 conexão',
			'cockpit.dbPanel.noConnections' => 'Nenhuma conexão ainda.',
			'cockpit.dbPanel.passwordRequired' => 'Senha não encontrada no host. Abra esta conexão e digite-a de novo — ela fica salva na máquina que executa o banco, não nesta.',
			'cockpit.dbNeo4jView.run' => 'Executar',
			'cockpit.dbNeo4jView.runHint' => 'Executar (⌘↵ / Ctrl+Enter)',
			'cockpit.dbNeo4jView.queryHint' => 'MATCH (n) RETURN n LIMIT 25',
			'cockpit.dbNeo4jView.saveQueryAs' => 'Salvar como',
			'cockpit.dbNeo4jView.noConnections' => 'Nenhuma conexão Neo4j ou Grafeo',
			'cockpit.dbNeo4jView.selectConnection' => 'Selecionar conexão',
			'cockpit.dbNeo4jView.unsaved' => 'Não salvo',
			'cockpit.dbNeo4jView.saved' => 'Salvo',
			'cockpit.dbNeo4jView.parameters' => 'Parâmetros',
			'cockpit.dbNeo4jView.parametersHint' => 'Objeto JSON, ex.: {"name": "Ana"}',
			'cockpit.dbNeo4jView.rowCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 linha', other: '${n} linhas', ), 
			'cockpit.dbNeo4jView.elapsed' => ({required Object ms}) => '${ms} ms',
			'cockpit.dbNeo4jView.noRows' => 'A consulta não retornou linhas.',
			'cockpit.dbNeo4jView.notRun' => 'Escreva uma consulta Cypher e execute.',
			'cockpit.dbNeo4jView.table' => 'Tabela',
			'cockpit.dbNeo4jView.json' => 'JSON',
			'cockpit.dbNeo4jView.copy' => 'Copiar',
			'cockpit.dbNeo4jView.copied' => 'Copiado',
			'cockpit.dbNeo4jView.columnsAlphabetical' => 'Colunas em ordem alfabética — o conector não preserva a ordem do RETURN. Use aliases com AS.',
			'cockpit.dbNeo4jView.graph' => 'Grafo',
			'cockpit.dbNeo4jView.nodeCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 nó', other: '${n} nós', ), 
			'cockpit.dbNeo4jView.relCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 relacionamento', other: '${n} relacionamentos', ), 
			'cockpit.dbNeo4jView.connectNodes' => 'Conectar nós',
			'cockpit.dbNeo4jView.connectNodesHint' => 'Busca também os relacionamentos entre os nós retornados (como o Neo4j Browser).',
			'cockpit.dbNeo4jView.fit' => 'Ajustar à tela',
			'cockpit.dbNeo4jView.node' => 'Nó',
			'cockpit.dbNeo4jView.relationship' => 'Relacionamento',
			'cockpit.dbNeo4jView.idLabel' => 'id',
			'cockpit.dbNeo4jView.noGraph' => 'Sem nós ou relacionamentos neste resultado. Troque para JSON ou Tabela.',
			'cockpit.dbNeo4jView.noProperties' => 'Sem propriedades.',
			'cockpit.dbMongoView.deleteDocumentTitle' => 'Excluir documento',
			'cockpit.dbMongoView.deleteDocumentMessage' => ({required Object id, required Object collection}) => 'Excluir o documento com _id ${id} de "${collection}"?',
			'cockpit.dbMongoView.filterHint' => 'Filtro — JSON, ex.: {"status": "active"}',
			'cockpit.dbMongoView.docCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 doc', other: '${n} docs', ), 
			'cockpit.dbMongoView.refresh' => 'Atualizar',
			'cockpit.dbMongoView.insertDocument' => 'Inserir documento',
			'cockpit.dbMongoView.noDocuments' => 'Nenhum documento nesta coleção.',
			'cockpit.dbMongoView.noDocumentsMatch' => 'Nenhum documento corresponde a este filtro.',
			'cockpit.dbMongoView.loadMore' => 'Carregar mais',
			'cockpit.dbMongoView.edit' => 'Editar',
			'cockpit.dbMongoView.insert' => 'Inserir',
			'cockpit.dbConnectionDialog.chooseFileTitle' => 'Escolher banco SQLite',
			'cockpit.dbConnectionDialog.file' => 'Arquivo',
			'cockpit.dbConnectionDialog.chooseFilePlaceholder' => 'Escolha um arquivo SQLite…',
			'cockpit.dbConnectionDialog.name' => 'Nome',
			'cockpit.dbConnectionDialog.password' => 'Senha',
			'cockpit.dbConnectionDialog.savePassword' => 'Salvar senha',
			'cockpit.dbConnectionDialog.allowWrites' => 'Permitir escrita (agentes)',
			'cockpit.dbConnectionDialog.allowWritesHint' => 'desligado = agentes só leem via CLI',
			'cockpit.dbConnectionDialog.visibleToAgents' => 'Visível para agentes',
			'cockpit.dbConnectionDialog.visibleToAgentsHint' => 'desligado = oculto da CLI, só na GUI',
			'cockpit.dbConnectionDialog.testing' => 'Testando conexão…',
			'cockpit.dbConnectionDialog.connectionOk' => 'Conexão OK',
			'cockpit.dbConnectionDialog.connectionFailed' => 'Falha na conexão',
			'cockpit.dbConnectionDialog.editTitle' => 'Editar conexão',
			'cockpit.dbConnectionDialog.newTitle' => 'Nova conexão',
			'cockpit.dbConnectionDialog.connectionString' => 'Connection string',
			'cockpit.dbConnectionDialog.invalidUrl' => 'URL de conexão inválida.',
			'cockpit.dbConnectionDialog.sshTunnel' => 'Túnel SSH',
			'cockpit.dbConnectionDialog.sshHost' => 'Host SSH',
			'cockpit.dbConnectionDialog.sshPort' => 'Porta SSH',
			'cockpit.dbConnectionDialog.sshUser' => 'Usuário SSH',
			'cockpit.dbConnectionDialog.privateKey' => 'Chave privada',
			'cockpit.dbConnectionDialog.choosePrivateKeyPlaceholder' => 'Escolha uma chave privada…',
			'cockpit.dbConnectionDialog.choosePrivateKeyDialogTitle' => 'Escolher chave privada SSH',
			'cockpit.dbConnectionDialog.keyPassphrase' => 'Senha da chave',
			'cockpit.dbConnectionDialog.savePassphrase' => 'Salvar senha da chave',
			'cockpit.dbConnectionDialog.passwordOnHost' => 'A senha fica salva no host, não nesta máquina.',
			'cockpit.dbConnectionDialog.chooseGraphFileTitle' => 'Escolher banco Grafeo',
			'cockpit.dbConnectionDialog.chooseGraphFilePlaceholder' => 'Escolha um arquivo Grafeo…',
			'cockpit.sshPrompts.unknownSshHostTitle' => 'Host SSH desconhecido',
			'cockpit.sshPrompts.neverConnected' => ({required Object endpoint}) => 'O Cockpit nunca se conectou a ${endpoint} antes.',
			'cockpit.sshPrompts.trustHint' => 'Confie apenas se esta fingerprint corresponder ao servidor. Você pode verificar no servidor com:',
			'cockpit.sshPrompts.trust' => 'Confiar',
			'cockpit.sshPrompts.sshKeyPassphraseTitle' => 'Senha da chave SSH',
			'cockpit.sshPrompts.unlockMessage' => ({required Object keyPath, required Object connectionName}) => 'Desbloqueie ${keyPath} para conectar "${connectionName}".',
			'cockpit.sshPrompts.keptInMemoryHint' => 'Mantida em memória até o Cockpit fechar. Para permitir que agentes usem esta conexão, ative "Salvar senha da chave" na conexão.',
			'cockpit.sshPrompts.unlock' => 'Desbloquear',
			'cockpit.projectsRail.workspaces' => 'Workspaces',
			'cockpit.projectsRail.keepAwakeOn' => 'Mantendo este computador acordado para acesso remoto. Clique para deixá-lo dormir de novo.',
			'cockpit.projectsRail.keepAwakeOff' => 'Manter este computador acordado para acesso remoto. Desliga sozinho quando o Cockpit reinicia.',
			'cockpit.projectsRail.keepAwakeBattery' => 'Acordado na bateria. Isso consome a bateria.',
			'cockpit.projectsRail.keepAwakeLid' => 'Fechar a tampa do notebook continua colocando-o para dormir.',
			'cockpit.projectsRail.newWorkspace' => 'Novo workspace',
			'cockpit.projectsRail.settings' => 'Configurações',
			'cockpit.projectsRail.mergeToParent' => 'Mesclar no pai',
			'cockpit.projectsRail.updateFromParent' => 'Atualizar a partir do pai',
			'cockpit.projectsRail.forkWorktree' => 'Criar worktree derivada',
			'cockpit.projectsRail.copyBranch' => 'Nome da branch',
			'cockpit.projectsRail.copyPath' => 'Caminho',
			'cockpit.projectsRail.publishBranch' => ({required Object branch, required Object remote}) => 'Publicar ${branch} em ${remote} e configurar o rastreamento da branch remota?',
			'cockpit.projectsRail.chooseRemote' => 'Escolha um remoto',
			'cockpit.projectsRail.noRemote' => 'Este repositório não tem remotos.',
			'cockpit.projectsRail.branchChanged' => 'A worktree não está mais nesta branch. Atualize e tente novamente.',
			'cockpit.projectsRail.noUpstream' => 'Esta branch não tem upstream. Faça push primeiro ou configure o rastreamento no Git.',
			'cockpit.projectsRail.openFailed' => ({required Object path}) => 'Não foi possível abrir ${path}.',
			'cockpit.projectsRail.remove' => 'Remover',
			'cockpit.projectsRail.moveToRealm' => 'Mover para realm',
			'cockpit.projectsRail.copyWorkspaceId' => 'ID do workspace',
			'cockpit.projectsRail.rename' => 'Renomear',
			'cockpit.projectsRail.close' => 'Fechar',
			'cockpit.projectsRail.newRealm' => 'Novo realm…',
			'cockpit.projectsRail.manageRealms' => 'Gerenciar realms…',
			'cockpit.projectsRail.noWorkspaces' => 'Nenhum workspace ainda.',
			'cockpit.projectsRail.sync' => 'Sincronizar',
			'cockpit.projectsRail.pull' => 'Pull',
			'cockpit.projectsRail.push' => 'Push',
			'cockpit.projectsRail.switchBranch' => 'Trocar branch…',
			'cockpit.projectsRail.createWorktree' => 'Criar worktree',
			'cockpit.projectsRail.terminalCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 terminal aberto', other: '${n} terminais abertos', ), 
			'cockpit.projectsRail.worktreeCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n, one: '1 worktree', other: '${n} worktrees', ), 
			'cockpit.projectsRail.expandWorktrees' => 'Expandir worktrees',
			'cockpit.projectsRail.collapseWorktrees' => 'Recolher worktrees',
			'cockpit.findBar.find' => 'Buscar',
			'cockpit.findBar.matchCase' => 'Diferenciar maiúsculas',
			'cockpit.findBar.wholeWord' => 'Palavra inteira',
			'cockpit.findBar.useRegex' => 'Usar expressão regular',
			'cockpit.findBar.previous' => 'Anterior (⇧⏎)',
			'cockpit.findBar.next' => 'Próximo (⏎)',
			'cockpit.findBar.close' => 'Fechar (Esc)',
			'cockpit.findBar.badPattern' => 'Padrão inválido',
			'cockpit.findBar.counter' => ({required Object current, required Object total}) => '${current} de ${total}',
			'cockpit.findBar.noResults' => 'Nenhum resultado',
			'cockpit.contentSearch.sectionSearch' => 'BUSCA',
			'cockpit.contentSearch.searchInFiles' => 'Buscar nos arquivos',
			'cockpit.contentSearch.matchCase' => 'Diferenciar maiúsculas',
			'cockpit.contentSearch.wholeWord' => 'Palavra inteira',
			'cockpit.contentSearch.useRegex' => 'Usar expressão regular',
			'cockpit.contentSearch.invalidRegex' => 'Expressão regular inválida.',
			'cockpit.contentSearch.typeToSearch' => 'Digite para buscar em todos os arquivos.',
			'cockpit.contentSearch.searching' => 'Buscando…',
			'cockpit.contentSearch.noResults' => 'Nenhum resultado.',
			'cockpit.topbar.collapseSidebar' => 'Recolher barra lateral',
			'cockpit.topbar.toggleFiles' => 'Mostrar/ocultar arquivos',
			'cockpit.topbar.filesUnavailable' => 'Arquivos indisponíveis no Cockpit',
			'cockpit.topbar.hideKeyboard' => 'Baixar teclado',
			'cockpit.tasks.hotReload' => 'Hot reload',
			'cockpit.tasks.hotRestart' => 'Hot restart',
			'cockpit.tasks.toggleDebugPaint' => 'Alternar debug paint',
			'cockpit.tasks.togglePlatform' => 'Alternar plataforma',
			'cockpit.tasks.quit' => 'Sair',
			'cockpit.notifications.agentFinished' => 'Agente terminou',
			'cockpit.notifications.open' => 'Abrir',
			'cockpit.notifications.agentNeedsAction' => 'Agente precisa de você',
			'cockpit.terminalLink.open' => 'Abrir',
			'cockpit.terminalLink.revealFinder' => 'Mostrar no Finder',
			'cockpit.terminalLink.revealExplorer' => 'Mostrar no Explorer',
			'cockpit.terminalLink.revealFolder' => 'Abrir pasta',
			'cockpit.terminalLink.copyPath' => 'Copiar caminho',
			'cockpit.terminalLink.openLink' => 'Abrir link',
			'cockpit.terminalLink.copyLink' => 'Copiar link',
			'cockpit.terminal.cwdFallbackWarning' => ({required Object requested, required Object path}) => 'Aviso: a pasta "${requested}" não existe. Este terminal abriu em "${path}".',
			'cockpit.terminal.workspaceEnvTracked' => ({required Object keys}) => 'Aviso: o .env.cockpit está rastreado pelo git (veio com o repositório). Injetado: ${keys}',
			'cockpit.remoteHost.addHost' => 'Adicionar host remoto',
			'cockpit.remoteHost.hostName' => 'Nome',
			'cockpit.remoteHost.sshTarget' => 'Destino SSH (usuário@host)',
			'cockpit.remoteHost.connecting' => ({required Object host}) => 'Conectando a ${host}…',
			'cockpit.remoteHost.openingTunnel' => 'Túnel SSH',
			'cockpit.remoteHost.installingServer' => 'Instalando servidor',
			'cockpit.remoteHost.handshake' => ({required Object version}) => 'Servidor ${version}',
			'cockpit.remoteHost.loadingWorkspace' => 'Carregando workspace…',
			'cockpit.remoteHost.reconnecting' => ({required Object host}) => 'Reconectando a ${host}…',
			'cockpit.remoteHost.offline' => ({required Object host}) => '${host} offline',
			'cockpit.remoteHost.remove' => 'Remover',
			'cockpit.remoteHost.reconnect' => 'Reconectar',
			'cockpit.remoteHost.installServer' => 'Instalar servidor',
			'cockpit.remoteHost.errSshUnreachable' => ({required Object host}) => 'Não foi possível alcançar ${host} via SSH. Está ligado e com o Login Remoto ativado?',
			'cockpit.remoteHost.errInstallFailed' => ({required Object host}) => 'Não foi possível instalar o servidor em ${host}.',
			'cockpit.remoteHost.errVersionMismatch' => 'Versão do servidor incompatível; atualize-o.',
			'cockpit.remoteHost.errDetail' => ({required Object detail}) => 'Detalhes: ${detail}',
			'cockpit.remoteHost.pickFolderTitle' => ({required Object host}) => 'Abrir pasta em ${host}',
			'cockpit.remoteHost.openHere' => 'Abrir aqui',
			'cockpit.remoteHost.emptyFolder' => 'Sem subpastas',
			'cockpit.remoteHost.newLocal' => 'Local',
			'cockpit.remoteHost.newRemote' => 'Remoto',
			'cockpit.remoteHost.chooseHost' => 'Escolher um host',
			'cockpit.remoteHost.newHostEntry' => 'Novo host…',
			'cockpit.remoteHost.editHost' => 'Editar host',
			'cockpit.remoteHost.userLabel' => 'Usuário',
			'cockpit.remoteHost.hostLabel' => 'Host / IP',
			'cockpit.remoteHost.portLabel' => 'Porta',
			'cockpit.remoteHost.authLabel' => 'Autenticação',
			'cockpit.remoteHost.authKey' => 'Chave SSH',
			'cockpit.remoteHost.authPassword' => 'Senha',
			'cockpit.remoteHost.passwordLabel' => 'Senha',
			'cockpit.remoteHost.passwordKeep' => 'Deixe em branco para manter a atual',
			'cockpit.remoteHost.errUser' => 'Usuário obrigatório',
			'cockpit.remoteHost.errHost' => 'Host obrigatório',
			'cockpit.remoteHost.errPassword' => 'Senha obrigatória',
			'cockpit.remoteHost.identityChoose' => 'Escolher…',
			'cockpit.remoteHost.identityEmpty' => 'Nenhuma chave selecionada',
			'cockpit.remoteHost.identityDialogTitle' => 'Selecione a chave privada SSH',
			'cockpit.remoteHost.errIdentity' => 'Escolha a chave privada para autenticar.',
			'cockpit.remoteHost.errHostKeyUnknown' => ({required Object host}) => 'O Cockpit ainda não confia em ${host}. Conecte de novo e confirme o fingerprint.',
			'cockpit.remoteHost.errHostKeyChanged' => ({required Object host}) => '${host} está apresentando uma chave SSH diferente da guardada. Se você não reinstalou essa máquina, pare e verifique — se reinstalou, remova a entrada antiga do ~/.ssh/known_hosts.',
			'cockpit.remoteHost.errHostBundleMissing' => ({required Object host}) => '${host} é Windows mas não tem o Cockpit instalado. O servidor remoto é instalado a partir do bundle do Cockpit que já está naquela máquina — instale o Cockpit lá e tente de novo.',
			'cockpit.remoteHost.errHostUnknownOs' => ({required Object host}) => 'Não foi possível identificar o sistema de ${host}. A conta pode ter shell restrito, ou nenhum shell.',
			'cockpit.remoteHost.errIdentityPublic' => 'Só a chave pública está aqui. Isso só funciona se a privada estiver no seu agente SSH; senão, escolha a privada (mesmo nome, sem .pub).',
			'cockpit.remoteHost.errIdentityNotKey' => 'Esse arquivo não parece uma chave privada.',
			'cockpit.remoteHost.errIdentityMissingFile' => 'Esse arquivo não existe mais.',
			'cockpit.remoteHost.errIdentityUnreadable' => 'Não foi possível ler esse arquivo.',
			'cockpit.browserPane.back' => 'Voltar',
			'cockpit.browserPane.forward' => 'Avançar',
			'cockpit.browserPane.reload' => 'Recarregar',
			'cockpit.browserPane.urlHint' => 'Digite a URL ou endereço',
			'cockpit.browserPane.go' => 'Ir',
			'cockpit.documentWindow.mediaNotSupported' => 'Áudio e vídeo abrem na janela principal do Cockpit.',
			'cockpit.documentWindow.fileNotFound' => ({required Object path}) => 'Arquivo não encontrado: ${path}',
			'cockpit.gallery.board.editObjectText' => 'Editar texto',
			'cockpit.gallery.board.strokeWidth' => 'Espessura da linha',
			'cockpit.gallery.board.selectedLineWidth' => 'Espessura das linhas selecionadas',
			'cockpit.gallery.board.bringFront' => 'Trazer para a frente',
			'cockpit.gallery.board.sendBack' => 'Enviar para trás',
			'cockpit.gallery.board.menuChanged' => 'A seleção mudou. Abra o menu novamente.',
			'cockpit.gallery.board.fileActions' => 'Importar ou exportar',
			'cockpit.gallery.board.exportDocument' => 'Exportar documento inteiro',
			'cockpit.gallery.board.exportSelection' => 'Exportar seleção',
			'cockpit.gallery.board.appendBoard' => 'Adicionar este documento ao canvas?',
			'cockpit.gallery.board.fitDocument' => 'Enquadrar documento',
			'cockpit.gallery.board.fitSelection' => 'Enquadrar seleção',
			'cockpit.gallery.board.diagramColor' => 'Cor do desenho',
			'cockpit.gallery.board.themeColor' => 'Padrão do tema',
			'cockpit.gallery.board.blue' => 'Azul',
			'cockpit.gallery.board.green' => 'Verde',
			'cockpit.gallery.board.amber' => 'Âmbar',
			'cockpit.gallery.board.red' => 'Vermelho',
			'cockpit.gallery.board.violet' => 'Violeta',
			'cockpit.gallery.board.cyan' => 'Ciano',
			'cockpit.gallery.board.emptyBoard' => 'Escolha uma forma e clique ou arraste para desenhar.',
			'cockpit.gallery.board.arrowStart' => 'Escolha a primeira forma ou arraste até o destino.',
			'cockpit.gallery.board.keyboardHelp' => 'Tab seleciona · Setas movem · Shift ×10 · C conecta',
			'cockpit.gallery.board.moveHere' => 'Mover para cá',
			'cockpit.gallery.board.moveDestination' => 'Clique onde deseja posicionar a seleção · Esc cancela',
			'cockpit.gallery.board.keyboardTarget' => ({required Object target}) => 'Destino: ${target}. Tab troca, Enter conecta, Esc cancela.',
			'cockpit.gallery.board.connectorEndpoints' => ({required Object from, required Object to}) => 'De ${from} para ${to}',
			'cockpit.gallery.board.arrowEnd' => 'Escolha a forma de destino.',
			'cockpit.gallery.board.diagramTypes' => 'Tipos de diagrama',
			'cockpit.gallery.board.replaceSource' => 'Substituir o código atual por este exemplo?',
			'cockpit.gallery.board.group' => 'Agrupar',
			'cockpit.gallery.board.ungroup' => 'Desagrupar',
			'cockpit.gallery.board.align' => 'Alinhar ao topo',
			'cockpit.gallery.board.distribute' => 'Distribuir horizontalmente',
			'cockpit.gallery.board.openFile' => 'Abrir',
			'cockpit.gallery.board.exportFile' => 'Exportar',
			'cockpit.gallery.board.importWarning' => 'Importar formas e conectores editáveis? Estilos, grupos e detalhes de objetos podem mudar.',
			'cockpit.gallery.board.exportWarning' => 'Exportar formas e conectores? A conversão simplifica estilos, grupos e desenhos Mermaid.',
			'cockpit.gallery.board.discard' => 'Descartar',
			'cockpit.gallery.board.importMmd' => 'Abrir arquivo Mermaid',
			'cockpit.gallery.board.exportMmd' => 'Exportar código Mermaid',
			'cockpit.gallery.board.preview' => 'Prévia',
			'cockpit.gallery.board.apply' => 'Aplicar',
			'cockpit.gallery.board.title' => 'Canvas Board',
			'cockpit.gallery.board.description' => 'Desenhe fluxogramas e esboços',
			'cockpit.gallery.board.select' => 'Selecionar',
			'cockpit.gallery.board.pan' => 'Navegar',
			'cockpit.gallery.board.pencil' => 'Lápis',
			'cockpit.gallery.board.text' => 'Texto',
			'cockpit.gallery.board.note' => 'Nota',
			'cockpit.gallery.board.process' => 'Processo',
			'cockpit.gallery.board.decision' => 'Decisão',
			'cockpit.gallery.board.arrow' => 'Conector',
			'cockpit.gallery.board.advanced' => 'Avançado',
			'cockpit.gallery.board.lane' => 'Raia',
			'cockpit.gallery.board.container' => 'Contêiner',
			'cockpit.gallery.board.service' => 'Serviço',
			'cockpit.gallery.board.undo' => 'Desfazer',
			'cockpit.gallery.board.delete' => 'Excluir',
			'cockpit.gallery.board.label' => 'Rótulo',
			'cockpit.gallery.board.labelChanged' => 'Este texto mudou no arquivo. Copie seu rascunho antes de pressionar Esc para carregar o texto salvo.',
			'cockpit.gallery.board.objectDeleted' => 'Este objeto foi excluído do arquivo. Copie seu rascunho antes de pressionar Esc para fechá-lo.',
			'cockpit.gallery.board.saveError' => 'Falha ao salvar o board',
			'cockpit.gallery.board.reload' => 'Recarregar',
			'cockpit.gallery.intro' => 'Documentos especiais do Cockpit para que você tenha o visual do que o agente de IA esteja fazendo.',
			'cockpit.gallery.createErrorTitle' => 'Não foi possível criar o arquivo',
			'cockpit.gallery.dbQuery.title' => 'Consulta de banco',
			'cockpit.gallery.dbQuery.description' => 'Editor SQL com grid de resultado, usando uma das conexões registradas.',
			'cockpit.gallery.cypherQuery.title' => 'Consulta Cypher',
			'cockpit.gallery.cypherQuery.description' => 'Editor Cypher com grid de resultado, usando uma conexão Neo4j ou Grafeo.',
			'cockpit.gallery.kanban.title' => 'Quadro kanban',
			'cockpit.gallery.kanban.description' => 'Colunas e cards gravados como markdown puro. Arraste, edite e comente.',
			'cockpit.gallery.layout.title' => 'Layout de panes',
			'cockpit.gallery.layout.description' => 'Terminais e splits para abrir de uma vez, estilo tmuxinator. Pode rodar sozinho em worktrees novas.',
			'cockpit.gallery.httpRequest.title' => 'Requests HTTP',
			'cockpit.gallery.httpRequest.description' => 'Escreva requests num arquivo e execute com a resposta ao lado.',
			'cockpit.gallery.html.title' => 'Visual HTML',
			'cockpit.gallery.html.description' => 'Uma página que o agente escreve e o Cockpit renderiza direto: mapa mental, diagrama, gráfico, o que precisar.',
			'cockpit.gallery.tasks.title' => 'Tarefas',
			'cockpit.gallery.tasks.description' => 'Comandos para rodar pelo painel de Tasks, como dev server, testes e build. Fica em .cockpit/tasks.json.',
			'cockpit.gallery.notebook.title' => 'Caderno',
			'cockpit.gallery.notebook.description' => 'Uma pasta de notas curtas com tags. O agente escreve, você lê e edita. Abre no Obsidian também.',
			'cockpit.gallery.workspaceEnv.title' => 'Env do workspace',
			'cockpit.gallery.workspaceEnv.description' => 'Variáveis injetadas em todo terminal deste workspace. Coloque tokens ou logins de API aqui em vez de colar no prompt do agente. Fica fora do git.',
			'cockpit.gallery.panel.title' => 'Painel',
			'cockpit.gallery.panel.description' => 'Uma página HTML com ponte para o app: os botões rodam comandos da CLI do Cockpit e do shell nesta máquina. Um playground para dashboards rápidos.',
			'cockpit.gallery.orchestration.title' => 'Agent Orchestration',
			'cockpit.gallery.orchestration.description' => 'Gerencie boxes de terminais e suas conexões em um documento portátil por worktree.',
			'cockpit.notebook.notes' => 'Notas',
			'cockpit.notebook.newNote' => 'Nova nota',
			'cockpit.notebook.searchPlaceholder' => 'Buscar notas',
			'cockpit.notebook.empty' => 'Nenhuma nota ainda. Crie uma, ou peça pro agente escrever aqui.',
			'cockpit.notebook.noMatch' => 'Nenhuma nota bate com o filtro.',
			'cockpit.notebook.selectNote' => 'Selecione uma nota',
			'cockpit.notebook.reload' => 'Recarregar do disco',
			'cockpit.notebook.untagged' => 'sem tag',
			'cockpit.notebook.saveFailed' => 'Não foi possível salvar a nota',
			'cockpit.notebook.createFailed' => 'Não foi possível criar a nota',
			'cockpit.notebook.addTag' => 'adicionar tag',
			'cockpit.notebook.untitled' => 'Sem título',
			'cockpit.notebook.deleteNote' => 'Apagar nota',
			'cockpit.notebook.deleteConfirm' => ({required Object name}) => 'Mover “${name}” pra lixeira?',
			'cockpit.notebook.imageFailed' => 'Não foi possível salvar a imagem',
			'cockpit.notebook.format.bold' => 'Negrito (⌘B)',
			'cockpit.notebook.format.italic' => 'Itálico (⌘I)',
			'cockpit.notebook.format.strike' => 'Riscado',
			'cockpit.notebook.format.heading1' => 'Título 1',
			'cockpit.notebook.format.heading2' => 'Título 2',
			'cockpit.notebook.format.heading3' => 'Título 3',
			'cockpit.notebook.format.bullets' => 'Lista',
			'cockpit.notebook.format.numbered' => 'Lista numerada',
			'cockpit.notebook.format.checklist' => 'Checklist',
			'cockpit.notebook.format.quote' => 'Citação',
			'cockpit.notebook.format.code' => 'Código inline (⌘E)',
			'cockpit.notebook.format.codeBlock' => 'Bloco de código',
			'cockpit.notebook.format.link' => 'Link (⌘K)',
			'cockpit.notebook.format.rule' => 'Divisor',
			'cockpit.notebook.format.noteLink' => 'Link pra uma nota ([[…]])',
			'cockpit.notebook.format.noteLinkSearch' => 'Buscar notas',
			'cockpit.notebook.format.image' => 'Inserir imagem…',
			'cockpit.notebook.backlinks' => 'Citada em',
			'cockpit.notebook.renameTag' => 'Renomear tag',
			'cockpit.notebook.deleteTag' => 'Apagar tag',
			'cockpit.notebook.deleteTagConfirm' => ({required Object name, required Object count}) => 'Remover “${name}” de ${count} notas? As notas ficam.',
			'cockpit.notebook.showList' => 'Mostrar lista de notas',
			'cockpit.notebook.hideList' => 'Ocultar lista de notas',
			'cockpit.layoutPreview.applyFailedTitle' => 'Não foi possível aplicar o layout',
			'cockpit.layoutPreview.applyInCockpit' => 'Aplicar no Cockpit',
			'cockpit.layoutPreview.applyNewWorkspace' => 'Abrir como novo workspace',
			'cockpit.layoutPreview.applyTo' => ({required Object workspace}) => 'Aplicar em ${workspace}',
			'cockpit.layoutPreview.autorunWorktree' => 'autorun: worktree. Este layout também é aplicado sozinho quando você cria uma worktree do workspace onde ele está.',
			'cockpit.layoutPreview.command' => 'Comando',
			'cockpit.layoutPreview.folder' => 'Pasta',
			'cockpit.layoutPreview.noCommand' => 'sem comando, abre um shell',
			'cockpit.layoutPreview.replaceConfirm' => 'Substituir layout',
			'cockpit.layoutPreview.replaceMessage' => ({required Object n}) => '${n} abas abertas deste workspace serão fechadas, inclusive as com trabalho em andamento.',
			'cockpit.layoutPreview.replaceTitle' => ({required Object workspace}) => 'Substituir o layout de ${workspace}?',
			'cockpit.layoutPreview.skippedTitle' => 'Não criados neste sistema',
			'cockpit.layoutPreview.splitDown' => 'divide abaixo',
			'cockpit.layoutPreview.splitRight' => 'divide à direita',
			'cockpit.layoutPreview.splitTab' => 'aba',
			'cockpit.layoutPreview.subtitle' => ({required Object n}) => 'Este layout abre ${n} terminais. Leia os comandos antes de aplicar.',
			'cockpit.telemetry.tooltip' => 'Telemetria',
			'cockpit.telemetry.title' => 'Telemetria',
			'cockpit.telemetry.liveRuns' => ({required Object n}) => '${n} ativos',
			'cockpit.telemetry.noWorkspace' => 'Abra um workspace para ver a telemetria dele.',
			'cockpit.telemetry.empty' => 'Nada aqui ainda.',
			'cockpit.telemetry.emptyFiltered' => 'Nada aqui ainda.',
			'cockpit.telemetry.searchHint' => 'Filtrar casos',
			'cockpit.telemetry.chipOpen' => 'Abertos',
			'cockpit.telemetry.chipNew' => 'Novos',
			'cockpit.telemetry.chipResolved' => 'Resolvidos',
			'cockpit.telemetry.chipIgnored' => 'Ignorados',
			'cockpit.telemetry.chipWarnings' => 'Avisos',
			'cockpit.telemetry.tagNew' => 'novo',
			'cockpit.telemetry.tagRegression' => 'regressão',
			'cockpit.telemetry.tagResolved' => 'resolvido',
			'cockpit.telemetry.tagIgnored' => 'ignorado',
			'cockpit.telemetry.srcTask' => 'task',
			'cockpit.telemetry.srcWrapper' => 'cockpit telemetry',
			'cockpit.telemetry.run' => ({required Object id}) => 'run ${id}',
			'cockpit.telemetry.resolve' => 'Marcar resolvido',
			'cockpit.telemetry.ignore' => 'Ignorar (some para os agentes também)',
			'cockpit.telemetry.reopen' => 'Reabrir',
			'cockpit.telemetry.clear' => 'Limpar ocorrências',
			'cockpit.telemetry.clearRun' => 'Limpar este run',
			'cockpit.telemetry.clearProject' => 'Limpar projeto',
			'cockpit.telemetry.openFile' => ({required Object location}) => 'Abrir ${location}',
			'cockpit.telemetry.showInTerminal' => 'Ver no terminal',
			'cockpit.telemetry.copyCommand' => 'Copiar comando da CLI',
			'cockpit.telemetry.copied' => 'Copiado',
			'cockpit.telemetry.statusOpen' => 'Aberto',
			'cockpit.telemetry.statusResolved' => 'Resolvido',
			'cockpit.telemetry.statusIgnored' => 'Ignorado',
			'cockpit.telemetry.occurrences' => 'Ocorrências',
			'cockpit.telemetry.inRuns' => ({required Object n}) => 'em ${n} runs',
			'cockpit.telemetry.first' => 'Primeira',
			'cockpit.telemetry.last' => 'Última',
			'cockpit.telemetry.origin' => 'Origem',
			'cockpit.telemetry.sectionStack' => 'Stack',
			'cockpit.telemetry.stackHint' => 'frames do projeto em destaque · clique abre o arquivo',
			'cockpit.telemetry.sectionCorrelated' => 'Log correlacionado',
			'cockpit.telemetry.correlatedHint' => 'o JSON mais próximo antes do erro, no mesmo run',
			'cockpit.telemetry.none' => 'nenhum',
			'cockpit.telemetry.sectionRuns' => 'Ocorrências por run',
			'cockpit.telemetry.runsHint' => 'mesma chave (cwd, comando): é assim que novo e regressão são calculados',
			'cockpit.telemetry.sectionContext' => 'Contexto cru',
			'cockpit.telemetry.contextHint' => 'linhas do terminal ao redor da última ocorrência',
			'cockpit.telemetry.current' => 'atual',
			'cockpit.telemetry.fingerprintHint' => ({required Object location}) => 'fingerprint = tipo + mensagem normalizada + ${location}',
			'cockpit.telemetry.blameUncommitted' => 'alterado no working tree',
			'cockpit.telemetry.blameCommit' => ({required Object ago, required Object sha}) => 'alterado ${ago} (${sha})',
			'cockpit.telemetry.justNow' => 'agora',
			'cockpit.telemetry.minutesAgo' => ({required Object n}) => 'há ${n} min',
			'cockpit.telemetry.hoursAgo' => ({required Object n}) => 'há ${n} h',
			'cockpit.telemetry.daysAgo' => ({required Object n}) => 'há ${n} d',
			'cockpit.telemetry.resolvedToast' => 'Resolvido. Se voltar num run futuro, reaparece como regressão.',
			'cockpit.telemetry.ignoredToast' => 'Ignorado. Os agentes não veem mais (salvo --include-ignored).',
			'cockpit.telemetry.clearedToast' => 'Ocorrências apagadas. As regras de triagem ficam.',
			'cockpit.telemetry.byHuman' => 'por você',
			'cockpit.telemetry.byAgent' => 'pelo agente',
			'cockpit.telemetry.caseTabTitle' => ({required Object type, required Object file}) => '${type} · ${file}',
			'cockpit.telemetry.srcApp' => 'App',
			'cockpit.telemetry.chipApp' => 'Cockpit',
			'cockpit.panelView.unavailable' => 'Painéis precisam da web view embutida, que ainda não existe no Linux.',
			'cockpit.panelView.openInBrowser' => 'Abrir no navegador',
			'cockpit.panelView.openAsHtml' => 'Abrir como HTML',
			'cockpit.cloneRepoDialog.menuItem' => 'Clonar repositório',
			'cockpit.cloneRepoDialog.title' => 'Clonar repositório Git',
			'cockpit.cloneRepoDialog.urlLabel' => 'URL do repositório (SSH ou HTTPS)',
			'cockpit.cloneRepoDialog.urlPlaceholder' => 'git@github.com:org/repo.git',
			'cockpit.cloneRepoDialog.paste' => 'Colar',
			'cockpit.cloneRepoDialog.parentLabel' => 'Pasta de destino',
			'cockpit.cloneRepoDialog.choose' => 'Escolher…',
			'cockpit.cloneRepoDialog.chooseParentDialogTitle' => 'Escolha onde clonar o repositório',
			'cockpit.cloneRepoDialog.folderLabel' => 'Nome da pasta',
			'cockpit.cloneRepoDialog.targetPreview' => ({required Object path}) => 'Clona em ${path}',
			'cockpit.cloneRepoDialog.errUrl' => 'Cole uma URL Git SSH (git@host:org/repo.git) ou HTTPS.',
			'cockpit.cloneRepoDialog.errParent' => 'Escolha uma pasta de destino existente.',
			'cockpit.cloneRepoDialog.errFolder' => 'Nome da pasta obrigatório, sem / ou \.',
			'cockpit.cloneRepoDialog.errExists' => ({required Object path}) => '${path} já existe e não está vazia.',
			'cockpit.cloneRepoDialog.cloneAction' => 'Clonar',
			'cockpit.cloneRepoDialog.progressTitle' => ({required Object name}) => 'Clonando ${name}',
			'cockpit.cloneRepoDialog.errFolderChars' => 'O Windows não aceita < > : " | ? * em nome de pasta.',
			'cockpit.cloneRepoDialog.errFolderReserved' => ({required Object name}) => '"${name}" é um nome reservado no Windows.',
			'cockpit.cloneRepoDialog.errFolderTrailing' => 'No Windows, nome de pasta não pode terminar com ponto ou espaço.',
			'cockpit.cloneRepoDialog.hintGitMissing' => 'Git não encontrado. Instale e tente de novo: no macOS rode xcode-select --install (ou brew install git); no Windows instale o Git for Windows (git-scm.com).',
			'cockpit.cloneRepoDialog.hintXcodeTools' => 'Faltam as Command Line Tools do macOS. Rode xcode-select --install no Terminal e tente de novo.',
			'cockpit.cloneRepoDialog.hintSshMissing' => 'SSH indisponível para esta URL. Use a URL HTTPS ou instale o OpenSSH (o Git for Windows já traz um).',
			'cockpit.cloneRepoDialog.hintHostKey' => 'A chave SSH do servidor não pôde ser verificada ou mudou. Confira o ~/.ssh/known_hosts antes de tentar de novo.',
			'cockpit.cloneRepoDialog.hintAuth' => 'Acesso negado ou repositório não encontrado. No SSH, teste sua chave com ssh -T git@github.com; no HTTPS, entre pelo gerenciador de credenciais do Git (ou gh auth login).',
			'settings.language.title' => 'Idioma',
			'settings.language.system' => 'Sistema',
			'settings.language.english' => 'Inglês',
			'settings.language.portugueseBr' => 'Português (BR)',
			'settings.language.spanish' => 'Espanhol',
			'settings.language.simplifiedChinese' => '简体中文',
			'settings.page.header.back' => 'Voltar',
			'settings.page.header.title' => 'Configurações',
			'settings.page.nav.explorer' => 'Explorer',
			'settings.page.nav.general' => 'Geral',
			'settings.page.nav.appearance' => 'Aparência',
			'settings.page.nav.terminal' => 'Terminal',
			'settings.page.nav.language' => 'Linguagem',
			'settings.page.nav.shortcuts' => 'Atalhos',
			'settings.page.nav.notifications' => 'Notificações',
			'settings.page.nav.automations' => 'Automações',
			'settings.page.nav.remoteHosts' => 'Hosts remotos',
			'settings.page.explorer.sectionNesting' => 'Aninhamento de arquivos',
			'settings.page.explorer.enabledTitle' => 'Ativar aninhamento',
			'settings.page.explorer.enabledDesc' => 'Agrupa arquivos relacionados sob o arquivo principal.',
			'settings.page.explorer.autoExpandTitle' => 'Expandir automaticamente',
			'settings.page.explorer.autoExpandDesc' => 'Abre os grupos aninhados ao carregar o explorer.',
			'settings.page.explorer.newPattern' => 'Novo padrão',
			'settings.page.explorer.patternsTitle' => 'Patterns',
			'settings.page.explorer.patternsDesc' => 'Pattern do arquivo principal à esquerda; patterns dos filhos separados por vírgula à direita. Use * no principal; os filhos podem usar:',
			'settings.page.explorer.parentPlaceholder' => 'Pattern principal',
			'settings.page.explorer.childrenPlaceholder' => 'Arquivos aninhados',
			'settings.page.explorer.remove' => 'Remover pattern',
			'settings.page.general.sectionEditor' => 'Editor',
			'settings.page.general.editorEngineTitle' => 'Motor',
			'settings.page.general.editorEngineCockpit' => 'Cockpit (padrão)',
			'settings.page.general.editorEngineNeovim' => 'Neovim',
			'settings.page.general.neovimChecking' => 'Procurando o Neovim…',
			'settings.page.general.neovimNotFound' => 'O Neovim não foi encontrado na PATH do seu shell.',
			'settings.page.general.neovimRefresh' => 'Verificar novamente',
			'settings.page.general.wordWrapTitle' => 'Quebra de linha',
			'settings.page.general.wordWrapDesc' => 'Quebra as linhas longas na largura do painel. Alt+Z (⌥Z no macOS) alterna pelo editor.',
			'settings.page.general.wordWrap.byLanguage' => 'Markdown e texto',
			'settings.page.general.wordWrap.always' => 'Todos os arquivos',
			'settings.page.general.wordWrap.off' => 'Desligada',
			'settings.page.general.showCockpitTitle' => 'Mostrar terminal do Cockpit',
			'settings.page.general.showCockpitDesc' => 'Mantém um workspace sem pasta, só de terminal, fixado no topo da barra lateral. Desligar fecha seus terminais.',
			'settings.page.general.launchAtStartupTitle' => 'Iniciar ao ligar',
			_ => null,
		} ?? switch (path) {
			'settings.page.general.launchAtStartupDesc' => 'Inicia o Cockpit automaticamente quando você faz login no computador.',
			'settings.page.general.sectionUpdates' => 'Atualizações',
			'settings.page.general.checkUpdatesTitle' => 'Verificar atualizações',
			'settings.page.general.checkUpdatesDesc' => 'Com que frequência o Cockpit deve procurar novas versões.',
			'settings.page.general.updateFrequency.daily' => 'Diariamente',
			'settings.page.general.updateFrequency.weekly' => 'Semanalmente',
			'settings.page.general.updateFrequency.monthly' => 'Mensalmente',
			'settings.page.general.updateFrequency.never' => 'Nunca',
			'settings.page.general.developerModeTitle' => 'Modo desenvolvedor',
			'settings.page.general.developerModeDesc' => 'Registra os erros e avisos do próprio Cockpit numa base separada da Telemetria (chip “Cockpit”) e liga as métricas de performance. Só serve a quem mantém o app.',
			'settings.page.diagnostics.sectionTitle' => 'Diagnóstico',
			'settings.page.diagnostics.logFileTitle' => 'Arquivo de log',
			'settings.page.diagnostics.logFileDesc' => ({required Object days, required Object path}) => 'Erros e eventos de inicialização são registrados aqui, mantidos por ${days} dias.\n${path}',
			'settings.page.diagnostics.unavailable' => 'indisponível',
			'settings.page.diagnostics.reveal' => 'Revelar',
			'settings.page.diagnostics.reportTitle' => 'Reportar um problema',
			'settings.page.diagnostics.reportDesc' => 'Abre uma issue pré-preenchida com sua versão, SO e log recente. Nada é enviado automaticamente — você revisa antes.',
			'settings.page.diagnostics.reportButton' => 'Reportar…',
			'settings.page.diagnostics.reportDialogTitle' => 'Relatório de problema',
			'settings.page.diagnostics.reportDialogError' => 'Reportado manualmente pelas Configurações.',
			'settings.page.diagnostics.reportDialogDescription' => 'Descreva o que deu errado na issue. O log recente está incluído abaixo e em "Copiar detalhes".',
			'settings.page.storage.sectionTitle' => 'Armazenamento',
			'settings.page.storage.locationTitle' => 'Local de armazenamento',
			'settings.page.storage.locationDesc' => ({required Object root}) => 'O Cockpit guarda seus projetos, layouts e configurações aqui. Aponte para uma pasta sincronizada para fazer backup.\n${root}',
			'settings.page.storage.useDefault' => 'Usar padrão',
			'settings.page.storage.working' => 'Trabalhando…',
			'settings.page.storage.change' => 'Alterar…',
			'settings.page.storage.resetTitle' => 'Redefinir o Cockpit',
			'settings.page.storage.resetDesc' => 'Exclui todos os dados locais — projetos, layouts, configurações e histórico do terminal — e volta ao local padrão.',
			'settings.page.storage.resetButton' => 'Redefinir…',
			'settings.page.storage.resetConfirm' => 'Redefinir',
			'settings.page.storage.resetDialogTitle' => 'Redefinir o Cockpit?',
			'settings.page.storage.resetDialogContent' => 'Isso exclui permanentemente todos os dados locais do Cockpit — projetos, layouts, configurações e histórico do terminal. Isso não pode ser desfeito. O Cockpit será fechado para você começar do zero.',
			'settings.page.storage.restartRequiredTitle' => 'Reinicialização necessária',
			'settings.page.storage.restartChangeFolderMessage' => ({required Object path}) => 'O Cockpit usará esta pasta a partir da próxima abertura:\n${path}',
			'settings.page.storage.restartUseDefaultMessage' => 'O Cockpit usará o local padrão do sistema a partir da próxima abertura. Seus dados na pasta personalizada permanecem intactos.',
			'settings.page.storage.restartResetMessage' => 'Todos os dados do Cockpit foram apagados. Reinicie para começar do zero.',
			'settings.page.storage.later' => 'Mais tarde',
			'settings.page.storage.quitCockpit' => 'Sair do Cockpit',
			'settings.page.storage.chooseFolderDialogTitle' => 'Escolha uma pasta para os dados do Cockpit',
			'settings.page.terminal.sectionDefaultTerminal' => 'Terminal padrão',
			'settings.page.terminal.engineTitle' => 'Motor',
			'settings.page.terminal.engineDesc' => 'Usado por novas abas de terminal e buffers de saída de tasks. Abas abertas mantêm o motor atual.',
			'settings.page.terminal.shellTitle' => 'Shell',
			'settings.page.terminal.shellDesc' => 'Qual shell novas abas de terminal abrem. A seta ao lado do + ainda abre qualquer outro, só para aquela aba.',
			'settings.page.terminal.noWslMessage' => 'Nenhuma distro WSL encontrada. Instale uma (wsl.exe --install) e reinicie o Cockpit para vê-la listada aqui.',
			'settings.page.terminal.sectionBehavior' => 'Comportamento',
			'settings.page.terminal.closeOnExitTitle' => 'Fechar a aba quando o shell encerrar',
			'settings.page.terminal.closeOnExitDesc' => 'Quando um shell termina sozinho (exit, Ctrl-D), fecha a aba em vez de deixar um terminal morto.',
			'settings.page.appearance.sectionTheme' => 'Tema',
			'settings.page.appearance.themeTitle' => 'Tema',
			'settings.page.appearance.themeDesc' => 'Cores do app, realce de código e paleta do terminal.',
			'settings.page.appearance.modeTitle' => 'Modo',
			'settings.page.appearance.modeDesc' => 'Qual variante do tema usar.',
			'settings.page.appearance.modeOnlyDark' => ({required Object theme}) => '"${theme}" só traz a variante escura, então isto não tem efeito.',
			'settings.page.appearance.modeOnlyLight' => ({required Object theme}) => '"${theme}" só traz a variante clara, então isto não tem efeito.',
			'settings.page.appearance.themeFileTitle' => 'Arquivo de tema',
			'settings.page.appearance.themeFileDesc' => 'Importe um tema de um arquivo JSON, ou exporte o tema ativo.',
			'settings.page.appearance.previewCode' => 'Código',
			'settings.page.appearance.previewTerminal' => 'Terminal',
			'settings.page.appearance.themeSystem' => 'Sistema',
			'settings.page.appearance.themeLight' => 'Claro',
			'settings.page.appearance.themeDark' => 'Escuro',
			'settings.page.appearance.sectionFonts' => 'Fontes',
			'settings.page.appearance.interfaceFontTitle' => 'Fonte da interface',
			'settings.page.appearance.interfaceFontDesc' => 'Usada em todo o aplicativo. Vazio = padrão do sistema.',
			'settings.page.appearance.interfaceSizeTitle' => 'Tamanho da interface',
			'settings.page.appearance.codeFontTitle' => 'Fonte do código',
			'settings.page.appearance.codeFontDesc' => 'Código e diffs. Vazio = padrão do sistema.',
			'settings.page.appearance.codeSizeTitle' => 'Tamanho do código',
			'settings.page.appearance.terminalFontTitle' => 'Fonte do terminal',
			'settings.page.appearance.terminalFontDesc' => 'Só o terminal. Vazio = padrão do sistema.',
			'settings.page.appearance.terminalSizeTitle' => 'Tamanho do terminal',
			'settings.page.appearance.terminalSizeDesc' => 'Desligado = segue o tamanho do código.',
			'settings.page.appearance.terminalSizeInherit' => 'Seguir o código',
			'settings.page.appearance.terminalWeightTitle' => 'Peso do terminal',
			'settings.page.appearance.terminalWeightDesc' => 'Telas de baixa densidade engrossam os traços. O automático afina só nelas e não mexe no Retina.',
			'settings.page.appearance.terminalWeightAuto' => 'Automático (pela tela)',
			'settings.page.appearance.terminalWeightLight' => 'Fino',
			'settings.page.appearance.terminalWeightNormal' => 'Normal',
			'settings.page.appearance.terminalWeightMedium' => 'Médio',
			'settings.page.appearance.terminalWeightSemiBold' => 'Seminegrito',
			'settings.page.appearance.sectionConversation' => 'Conversa',
			'settings.page.appearance.pinUserMessageTitle' => 'Fixar mensagem do usuário',
			'settings.page.appearance.pinUserMessageDesc' => 'A pergunta fica fixa no topo enquanto a resposta rola.',
			'settings.page.appearance.importTheme' => 'Importar…',
			'settings.page.appearance.exportTheme' => 'Exportar…',
			'settings.page.appearance.deleteTheme' => 'Remover',
			'settings.page.appearance.importThemeDialog' => 'Escolha um arquivo de tema',
			'settings.page.appearance.exportThemeDialog' => 'Salvar tema como',
			'settings.page.appearance.themeImported' => ({required Object name}) => 'Tema "${name}" importado.',
			'settings.page.appearance.themeExported' => 'Tema salvo.',
			'settings.page.appearance.themeDeleted' => 'Tema removido.',
			'settings.page.appearance.fontPickerTitle' => 'Escolher uma fonte',
			'settings.page.appearance.fontPickerSearch' => 'Buscar fontes',
			'settings.page.appearance.fontPickerEmpty' => 'Nenhuma fonte correspondente nesta máquina.',
			'settings.page.appearance.fontPickerBundled' => 'inclusa',
			'settings.page.appearance.fontPickerCustom' => 'Não está na lista? Digite o nome exato da família.',
			'settings.page.appearance.fontPickerCustomHint' => 'Nome da família',
			'settings.page.appearance.fontPickerUse' => 'Usar',
			'settings.page.appearance.fontPickerDefault' => 'Padrão',
			'settings.page.appearance.fontMissing' => 'Não encontrada nesta máquina — usando o fallback.',
			'settings.page.appearance.sectionLayout' => 'Layout',
			'settings.page.appearance.swapPanelsTitle' => 'Inverter panes',
			'settings.page.appearance.swapPanelsDesc' => 'Coloca os workspaces à direita e arquivos, busca, git e banco à esquerda.',
			'settings.page.notifications.sectionTitle' => 'Notificações',
			'settings.page.notifications.enableTitle' => 'Ativar notificações',
			'settings.page.notifications.enableDesc' => 'Avisar quando um agente terminar uma resposta e a janela não estiver em foco.',
			'settings.page.notifications.systemPermissionTitle' => 'Permissão do sistema',
			'settings.page.notifications.grantedDesc' => 'O Cockpit tem permissão para enviar notificações.',
			'settings.page.notifications.notGrantedDesc' => 'O macOS ainda não concedeu acesso a notificações.',
			'settings.page.notifications.granted' => 'Concedido',
			'settings.page.notifications.requestPermission' => 'Solicitar permissão',
			'settings.page.notifications.soundsTitle' => 'Sons',
			'settings.page.notifications.soundVolumeTitle' => 'Volume',
			'settings.page.notifications.soundTurnDone' => 'Turno concluído',
			'settings.page.notifications.soundTurnDoneDesc' => 'Um agente terminou o turno.',
			'settings.page.notifications.soundActionRequired' => 'Ação necessária',
			'settings.page.notifications.soundActionRequiredDesc' => 'Um agente está esperando sua aprovação ou resposta.',
			'settings.page.notifications.soundDefault' => 'Padrão',
			'settings.page.notifications.soundCustom' => ({required Object name}) => 'Personalizado: ${name}',
			'settings.page.notifications.soundChooseFile' => 'Escolher arquivo',
			'settings.page.notifications.soundReset' => 'Voltar ao padrão',
			'settings.page.notifications.soundOnActiveTab' => 'Tocar também com a aba ativa',
			'settings.page.notifications.soundPreview' => 'Ouvir',
			'settings.page.shortcuts.notCustomizable' => 'Os atalhos de teclado ainda não são personalizáveis.',
			'settings.page.languages.sectionFormatting' => 'FORMATAÇÃO',
			'settings.page.languages.formatOnSaveTitle' => 'Formatar ao salvar',
			'settings.page.languages.formatOnSaveDesc' => 'Formata o arquivo automaticamente ao salvar (⌘S).',
			'settings.page.languages.sectionLanguageServers' => 'SERVIDORES DE LINGUAGEM',
			'settings.page.languages.footerNote' => 'Erros e formatação usam o language server de cada linguagem. O Cockpit não instala servidores — ele usa o que já está na sua máquina. ● responde · ○ não encontrado ou comando inválido (instale o servidor ou ajuste o comando).',
			'settings.page.languages.serverCommandLabel' => 'Comando do language server',
			'settings.page.languages.formatterCommandLabel' => 'Comando do formatador (opcional)',
			'settings.page.languages.formatterHint' => 'Formatador externo com o placeholder %FILE%. Tem prioridade sobre o formatador do LSP quando definido.',
			'settings.page.languages.resetToDefault' => 'Redefinir para o padrão',
			'settings.page.languages.saveAndRestart' => 'Salvar e reiniciar',
			'settings.page.languages.statusResponds' => 'Servidor responde',
			'settings.page.languages.statusNotFound' => 'Servidor não encontrado ou comando inválido',
			'settings.page.automations.sectionCommitMessages' => 'Mensagens de commit',
			'settings.page.automations.harness' => 'Harness',
			'settings.page.automations.harnessDiscovering' => 'Procurando harnesses de linha de comando instalados…',
			'settings.page.automations.harnessNoneFound' => 'Nenhum harness compatível foi encontrado no PATH.',
			'settings.page.automations.harnessConfiguredUnavailable' => ({required Object harness}) => '${harness} está configurado, mas indisponível.',
			'settings.page.automations.harnessChoose' => 'Escolha a CLI usada para gerar mensagens de commit.',
			'settings.page.automations.harnessRefresh' => 'Atualizar harnesses instalados',
			'settings.page.automations.notConfigured' => 'Não configurado',
			'settings.page.automations.model' => 'Modelo',
			'settings.page.automations.modelUnavailable' => 'A lista de modelos fica indisponível até o harness ser encontrado.',
			'settings.page.automations.modelCliOnly' => 'Este harness usa o modelo padrão da própria CLI.',
			'settings.page.automations.modelCliDefault' => 'Padrão da CLI',
			'settings.page.automations.modelAuto' => 'Auto',
			'settings.page.automations.modelSearch' => ({required Object count}) => 'Buscar entre ${count} modelos…',
			'settings.page.automations.modelAutoRouted' => 'Este harness escolhe o modelo automaticamente.',
			'settings.page.automations.modelAccountOnly' => 'Só aparecem os modelos liberados na sua conta.',
			'settings.page.automations.generateFromSourceControl' => 'Gerar pelo Controle de Versão',
			'settings.page.automations.generateFromSourceControlDescription' => 'O Cockpit envia apenas o diff selecionado e os assuntos dos commits recentes. Padrões comuns de credenciais e arquivos sensíveis são redigidos antes de o harness rodar.',
			'settings.page.automations.discoveryFailed' => 'Não foi possível descobrir os harnesses de automação instalados.',
			'settings.page.automations.staleModel' => ({required Object model, required Object harness}) => 'O modelo "${model}" não está mais disponível para ${harness}. Usando o padrão da CLI; escolha outro modelo em Configurações se precisar.',
			'settings.page.automations.recommendedSuffix' => 'Recomendado',
			'settings.remoteHosts.title' => 'Hosts remotos',
			'settings.remoteHosts.description' => 'Máquinas que você acessa por SSH. Adicionar um host aqui é o mesmo que adicionar pelo menu "+" do workspace.',
			'settings.remoteHosts.empty' => 'Nenhum host remoto ainda.',
			'settings.remoteHosts.add' => 'Adicionar host',
			'settings.remoteHosts.edit' => 'Editar',
			'settings.remoteHosts.reconnect' => 'Reconectar',
			'settings.remoteHosts.remove' => 'Remover',
			'settings.remoteHosts.removeTitle' => 'Remover host',
			'settings.remoteHosts.removeMessage' => ({required Object name}) => 'Remover "${name}" e todos os workspaces dele? Nada é apagado no host.',
			'settings.remoteHosts.workspacesCount' => ({required Object count}) => '${count} workspace(s)',
			'settings.remoteHosts.deviceKeyTitle' => 'Chave deste dispositivo',
			'settings.remoteHosts.deviceKeyDesc' => 'Adicione esta chave pública ao ~/.ssh/authorized_keys do host para este dispositivo poder conectar.',
			'settings.remoteHosts.deviceKeyCopy' => 'Copiar chave pública',
			'settings.remoteHosts.deviceKeyCopied' => 'Chave pública copiada',
			'settings.remoteHosts.statusConnected' => 'Conectado',
			'settings.remoteHosts.statusConnecting' => 'Conectando…',
			'settings.remoteHosts.statusReconnecting' => 'Reconectando…',
			'settings.remoteHosts.statusOffline' => 'Offline',
			'settings.remoteHosts.statusIdle' => 'Não conectado',
			'settings.remoteHosts.helpTitle' => 'Como funciona',
			'settings.remoteHosts.helpBody' => 'O Cockpit conecta na sua máquina por SSH e fala com um servidor pequeno que roda os terminais, arquivos e git lá. O host precisa ter o Cockpit (desktop) ou o cockpit-server instalado e rodando, e a chave pública deste dispositivo adicionada no ~/.ssh/authorized_keys dele.',
			'automation.error.unavailable' => ({required Object harness}) => '${harness} não está instalado ou não está no PATH.',
			'automation.error.modelUnavailable' => ({required Object model, required Object harness}) => 'O modelo "${model}" não está disponível para ${harness}. Escolha outro modelo em Configurações.',
			'automation.error.authentication' => ({required Object harness, required Object detail}) => '${harness}: ${detail}',
			'automation.error.timeout' => ({required Object harness, required Object seconds}) => '${harness} não respondeu em ${seconds} segundos.',
			'automation.error.cancelled' => 'A geração da mensagem de commit foi cancelada.',
			'automation.error.process' => ({required Object harness, required Object detail}) => '${harness}: ${detail}',
			'automation.error.processNoDetail' => ({required Object harness}) => '${harness} não conseguiu gerar uma mensagem de commit.',
			'automation.error.invalidResponse' => 'A automação devolveu uma mensagem de commit vazia.',
			'automation.error.busy' => 'Já há uma mensagem de commit sendo gerada.',
			'automation.error.unknown' => 'A automação não conseguiu gerar uma mensagem de commit.',
			'automation.error.noWorkspace' => 'Nenhum workspace selecionado.',
			'automation.error.fileOutsideWorkspace' => 'O arquivo está fora das raízes do workspace.',
			'automation.error.fileUnreadable' => ({required Object detail}) => 'Não foi possível ler o arquivo: ${detail}',
			'automation.error.binaryFile' => 'Não é possível gerar mensagem de commit para um arquivo binário.',
			'automation.error.noFileChanges' => 'Não há mudanças a descrever neste arquivo.',
			'automation.error.noStagedChanges' => 'Não há mudanças no stage a descrever.',
			'automation.error.multipleRepositories' => 'As mudanças no stage pertencem a repositórios diferentes. Gere uma de cada vez.',
			'automation.error.diffUnavailable' => 'Não foi possível ler o diff.',
			'automation.error.notConfigured' => 'Configure um harness de mensagem de commit em Configurações.',
			'fileOperation.error.alreadyExists' => ({required Object name}) => 'Já existe: “${name}”.',
			'fileOperation.error.notFound' => ({required Object name}) => 'Não encontrado: “${name}”.',
			'fileOperation.error.invalidPath' => 'Caminho inválido.',
			'fileOperation.error.emptyName' => 'O nome não pode ficar vazio.',
			'fileOperation.error.noWorkspace' => 'Nenhum workspace selecionado.',
			'fileOperation.error.cannotMoveIntoItself' => 'Não é possível mover uma pasta para dentro dela mesma.',
			'fileOperation.error.clipboardEmpty' => 'A área de transferência está vazia.',
			'fileOperation.error.notScratchTab' => 'Esta aba não é um arquivo temporário.',
			'fileOperation.error.writeFailed' => 'Não foi possível gravar o arquivo.',
			'fileOperation.error.formatterEmptyCommand' => 'Comando de formatação vazio.',
			'fileOperation.error.formatterMissingPlaceholder' => 'O comando de formatação precisa incluir o placeholder %FILE%.',
			'fileOperation.error.formatterTimeout' => 'O formatador excedeu o tempo limite.',
			'fileOperation.error.formatterExitCode' => ({required Object code}) => 'O formatador saiu com código ${code}.',
			'fileOperation.error.formatterFailed' => 'Não foi possível executar o formatador.',
			'fileOperation.error.osFailure' => ({required Object detail}) => '${detail}',
			'fileOperation.error.nameHasSlash' => 'O nome não pode conter “/”.',
			'fileOperation.error.invalidName' => 'Nome inválido.',
			'fileOperation.error.remoteDropUnsupported' => 'Soltar arquivos num workspace remoto ainda não é suportado.',
			'graphSubagent.badge' => 'SUBAGENTE TEMPORÁRIO',
			'graphSubagent.nameFallback' => 'Subagente',
			'graphSubagent.active' => '● em execução',
			'graphSubagent.disconnected' => '◌ host desconectado',
			'graphSubagent.tooltip' => ({required Object type, required Object id, required Object harness, required Object tab, required Object time}) => 'Subagente temporário: ${type}\nID: ${id}\nFerramenta: ${harness}\nControlado pela aba ${tab}\nIniciado: ${time}\nTokens/contexto: indisponíveis neste hook\nFonte: hook SubagentStart',
			'graphView.legend' => 'LEGENDA',
			'graphView.working' => 'Trabalhando',
			'graphView.waiting' => 'Aguardando',
			'graphView.idle' => 'Ocioso',
			'graphView.starting' => 'Iniciando',
			'graphView.ended' => 'Encerrado',
			'graphView.disconnected' => 'Host desconectado',
			'graphView.unknown' => 'Desconhecido',
			'graphView.planned' => 'Vínculo planejado',
			'graphView.observed' => 'Troca observada',
			'graphView.temporary' => 'Subagente temporário',
			'graphView.unresolvedPeer' => 'Destinatário Claude',
			'graphView.unresolvedPeerHint' => 'Aba ainda não identificada',
			'graphView.unresolvedPeerTooltip' => ({required Object address}) => 'Mensagem observada para ${address}. O Cockpit ainda não identificou uma aba correspondente; nenhuma conexão entre terminais foi presumida.',
			'graphView.noRole' => 'Função não definida',
			'graphView.terminal' => 'Terminal',
			'graphView.defaultModel' => 'Modelo padrão',
			'graphView.context' => ({required Object percent}) => 'Contexto ${percent}%',
			'graphView.contextUnavailable' => 'Contexto indisponível',
			'graphView.compactHint' => 'Compactação sugerida',
			'graphView.handoffHint' => 'Prepare um handoff',
			'graphView.connections' => 'Conexões',
			'graphView.noConnections' => 'Sem conexões planejadas',
			'graphView.openTerminal' => 'Abrir terminal',
			'graphView.controlledBy' => 'Controlado pelo terminal principal',
			'graphView.tokens' => ({required Object count}) => 'Tokens: ${count}',
			'graphView.metrics' => 'MÉTRICAS',
			'graphView.source' => ({required Object value}) => 'Fonte: ${value}',
			'graphView.updated' => ({required Object value}) => 'Atualizado: ${value}',
			'graphView.tooltipSession' => 'SESSÃO',
			'graphView.tooltipContext' => 'CONTEXTO E TOKENS',
			'graphView.tooltipMachine' => 'MÁQUINA',
			'graphView.tooltipIdentity' => ({required Object tool, required Object model, required Object status}) => '${tool} · ${model} · ${status}',
			'graphView.tooltipUsage' => ({required Object used, required Object window}) => '${used} / ${window} tokens de contexto',
			'graphView.tooltipCpu' => ({required Object value}) => 'CPU ${value}%',
			'graphView.tooltipRam' => ({required Object value}) => 'RAM ${value} MiB',
			'graphView.tooltipSourceUpdated' => ({required Object source, required Object time}) => '${source} · ${time}',
			'graphView.tooltipReason' => ({required Object reason}) => 'Indisponível: ${reason}',
			'theme.error.io' => 'Não foi possível ler ou gravar o arquivo do tema.',
			'theme.error.ioDetail' => ({required Object detail}) => 'Não foi possível ler ou gravar o arquivo do tema: ${detail}',
			'theme.error.malformedJson' => ({required Object detail}) => 'Este arquivo não é um JSON válido: ${detail}',
			'theme.error.invalidTheme' => 'Este arquivo não é um tema válido.',
			'theme.error.reservedId' => 'Este tema usa o id de um tema nativo. Mude o "id" no arquivo e importe de novo.',
			'theme.error.notAnObject' => ({required Object field}) => 'Esperava um objeto em "${field}".',
			'theme.error.missingField' => ({required Object field}) => 'Falta o campo obrigatório "${field}".',
			'theme.error.badColor' => ({required Object value, required Object field}) => '"${value}" em "${field}" não é uma cor. Use #RGB, #RRGGBB ou #RRGGBBAA.',
			'theme.error.unknownBase' => ({required Object value}) => 'Tema base "${value}" desconhecido em "extends".',
			'theme.error.noVariants' => 'O tema não declara nenhum variant. Adicione "dark", "light" ou os dois em "variants".',
			'workspaceView.terminals' => 'Terminais',
			'workspaceView.boxes' => 'Lista',
			'workspaceView.graph' => 'Grafo',
			'workspaceView.newTerminal' => 'Novo terminal',
			'workspaceView.configure' => 'Configurar terminal',
			'workspaceView.closeInspector' => 'Fechar inspector',
			'workspaceView.search' => 'Buscar nome ou função',
			'workspaceView.allStates' => 'Todos os estados',
			'workspaceView.name' => 'Terminal',
			'workspaceView.state' => 'Estado',
			'workspaceView.tool' => 'Ferramenta',
			'workspaceView.role' => 'Função',
			'workspaceView.context' => 'Contexto',
			'workspaceView.optionalRole' => 'Função (opcional)',
			'workspaceView.model' => 'Modelo (vazio = padrão)',
			'workspaceView.noTool' => 'Nenhuma',
			'workspaceView.shell' => 'Shell',
			'workspaceView.working' => 'Trabalhando',
			'workspaceView.waiting' => 'Aguardando',
			'workspaceView.idle' => 'Ocioso',
			'workspaceView.closed' => 'Encerrado',
			'workspaceView.disconnected' => 'Desconectado',
			'workspaceView.unavailable' => 'Indisponível',
			'workspaceView.noRole' => 'Adicionar função',
			'workspaceView.noBoxes' => 'Nenhum terminal ainda',
			'workspaceView.noMatches' => 'Nenhum terminal corresponde à busca',
			'workspaceView.selectBox' => 'Selecione uma box para visualizar o terminal',
			'workspaceView.noSession' => 'Este terminal não tem sessão',
			'workspaceView.startShell' => 'Iniciar terminal',
			'workspaceView.openTerminal' => 'Abrir em Terminais',
			'workspaceView.save' => 'Salvar',
			'workspaceView.saved' => 'Configuração salva',
			'workspaceView.startCli' => 'Iniciar CLI',
			'workspaceView.cliLaunchQueued' => 'Na fila para iniciar',
			'workspaceView.cliLaunchAlreadyQueued' => 'Já há uma partida do CLI na fila para este terminal.',
			'workspaceView.cliLaunchChanged' => 'O terminal mudou antes da partida do CLI.',
			'workspaceView.cliLaunchMemoryPressure' => 'A memória do Windows está sob pressão. Tente iniciar o CLI quando houver memória disponível.',
			'workspaceView.compact' => 'Compactar contexto',
			'workspaceView.handoff' => 'Preparar handoff',
			'workspaceView.handoffTitle' => 'Resumo de handoff',
			'workspaceView.handoffHelp' => 'Descreva o estado atual e os próximos passos. O resumo será copiado para a nova sessão.',
			'workspaceView.handoffReady' => 'Nova sessão preparada. Cole o resumo copiado quando a ferramenta estiver pronta.',
			'workspaceView.handoffSessionReady' => 'Nova sessão preparada',
			'workspaceView.handoffCopyUnavailable' => 'A sessão foi criada, mas o resumo não foi copiado. Selecione e copie o resumo abaixo para continuar.',
			'workspaceView.handoffSessionLabel' => 'Sessão',
			'workspaceView.connections' => 'Conexões',
			'workspaceView.noConnections' => 'Sem conexões',
			'workspaceView.cancel' => 'Cancelar',
			'workspaceView.error' => 'Não foi possível atualizar a box',
			'workspaceView.planned' => 'Conexão planejada',
			'workspaceView.observed' => 'Atividade observada',
			'workspaceView.temporary' => 'Subagente temporário',
			'workspaceView.linkBoxes' => 'Ligar terminais',
			'workspaceView.selectEndpoints' => 'Selecione origem e destino',
			'workspaceView.zoomFit' => 'Redefinir zoom',
			'workspaceView.session' => 'Sessão',
			'workspaceView.configuration' => 'Configuração',
			'workspaceView.nameRequired' => 'Informe um nome para o terminal',
			'workspaceView.removeLink' => 'Remover conexão',
			'workspaceView.handoffSummary' => 'Resumo',
			'workspaceView.copyRole' => 'Copiar função',
			'workspaceView.showInspector' => 'Mostrar inspector',
			'workspaceView.addConnection' => 'Ligar a outro terminal',
			'workspaceView.actions' => 'Ações',
			'workspaceView.closeTerminal' => 'Ocultar terminal',
			'workspaceView.legend' => 'Legenda',
			'workspaceView.portableHint' => 'Salvo no arquivo .orc. Ações de sessão ficam no menu do terminal.',
			'terminalAttachment.importing' => ({required Object completed, required Object total}) => 'Copiando anexos: ${completed}/${total}',
			'terminalAttachment.nativeImage' => 'Colagem da imagem solicitada ao agente.',
			'terminalAttachment.referenced' => 'Referências locais inseridas.',
			'terminalAttachment.remoteUnavailable' => 'Arquivos e imagens ainda não são aceitos em terminais remotos. Cole texto ou transfira o arquivo para o host.',
			'terminalAttachment.failed' => ({required Object detail}) => 'Não foi possível inserir alguns anexos: ${detail}',
			'orchestration.newTerminal' => 'Novo terminal',
			'orchestration.reload' => 'Recarregar',
			'orchestration.savePending' => 'Alterações não salvas',
			'orchestration.removed' => 'Uma definição foi removida do arquivo. Encerrar o terminal?',
			'orchestration.closeTerminal' => 'Encerrar terminal',
			'orchestration.restoreDefinition' => 'Manter terminal e restaurar definição',
			'orchestration.directory' => 'Diretório relativo à worktree',
			'orchestration.openTerminal' => 'Ir para terminal',
			'orchestration.importTitle' => 'Importar configuração existente?',
			'orchestration.importHelp' => 'Encontramos boxes do PR #269. Você pode incluir suas funções, ferramentas, ordem, posições e conexões no novo documento. Os terminais atuais serão incluídos em ambos os casos.',
			'orchestration.createWithoutImport' => 'Criar sem importar',
			'orchestration.importLegacy' => 'Importar configuração',
			'orchestration.noCli' => 'Nenhuma CLI detectada',
			'orchestration.connectedCli' => 'CLI conectada',
			'orchestration.needsInput' => 'Precisa da sua atenção',
			'orchestration.newActivity' => 'Novo resultado',
			'orchestration.roleMissing' => 'Sem função definida. Consulte o agente conectado para sugerir uma função.',
			'orchestration.askRole' => 'Consultar agente sobre a função',
			'orchestration.askingRole' => 'Aguardando o agente…',
			'orchestration.roleSuggestion' => 'Função sugerida — revise antes de salvar',
			'orchestration.useSuggestion' => 'Usar sugestão',
			'orchestration.discardSuggestion' => 'Descartar',
			'orchestration.roleNoAgent' => 'Nenhuma CLI detectada neste terminal.',
			'orchestration.roleBusy' => 'Aguarde o agente ficar ocioso para consultar.',
			'orchestration.roleChanged' => 'O terminal ou documento mudou. Consulte novamente.',
			'orchestration.roleTimeout' => 'O agente não retornou uma sugestão a tempo. Tente novamente ou preencha a função manualmente.',
			'orchestration.roleInvalid' => 'O agente retornou uma sugestão de função inválida.',
			'orchestration.noBoxSelected' => 'Selecione um terminal na lista ou no grafo para trabalhar nele.',
			_ => null,
		};
	}
}
