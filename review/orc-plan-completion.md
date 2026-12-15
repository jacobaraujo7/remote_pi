# Ajustes do Agent Orchestration

Registro de 14/12/2026. A branch `feature/orc-plan-completion` reaproveita a implementação local de menu e divisão lateral em `1394affc`, baseada em `main` (`3d66d4af`). O destino de integração é `main`. A implementação e sua validação são responsabilidade do Codex nesta worktree. A próxima etapa é a revisão pelo mantenedor do ORC e a reconciliação dos arquivos compartilhados se o PR de desempenho entrar primeiro.

| Mudança relacionada | Destino e responsável | Estado e encaminhamento |
| --- | --- | --- |
| [#358](https://github.com/jacobaraujo7/remote_pi/pull/358) | `main`, Thiago Moregola | Integrado em `e67d0322`. A implementação usa os controles de Start CLI já restaurados. |
| [#362](https://github.com/jacobaraujo7/remote_pi/pull/362) | `main`, `moregola` | Aberto. Continuar a frente de desempenho separadamente. O patch toca o lançador, a sessão e a view do ORC. Revisar a sobreposição na integração. |
| [#298](https://github.com/jacobaraujo7/remote_pi/pull/298) | `main`, `Quost` | Aberto. Continuar os atalhos e a confirmação de fechamento de abas em seu próprio PR. |
| [#323](https://github.com/jacobaraujo7/remote_pi/pull/323) | `main`, `cfbraun` | Aberto. Continuar o ciclo de abas externas em seu próprio PR. O ciclo interno foi validado com xterm. |
| [#351](https://github.com/jacobaraujo7/remote_pi/pull/351) | `main`, `pretodev` | Aberto. Continuar a bifurcação de sessões separadamente. |

A lista usa a divisão lateral, os diálogos de configuração e handoff mantêm as ações acessíveis, a remoção usa o ID portátil da caixa em qualquer estado de sessão e Start CLI passa a função como mensagem inicial no terminal. O layout e os bindings continuam em estado local.

A análise estática do diff passou. Passaram 58 testes focados em controlador, contexto, interface xterm e passagem de argumentos. A verificação de argumentos executou Bash e Windows PowerShell com programas de teste no lugar dos agentes, incluindo uma chamada a executável nativo no PowerShell. A compilação local de Ghostty falhou em Zig ao executar `uucode_generate.exe`. A suíte focada usou a biblioteca pré-compilada, com a qual os dois testes específicos do motor Ghostty não concluíram. A aceitação com Ghostty, agentes reais e macOS segue pendente.


## QA de retomada do Codex no Windows

| Antes | Depois | Verificação |
| --- | --- | --- |
| O piloto podia ler o estado privado do Cockpit e ainda iniciar o Codex com a configuração padrão do usuário. Um aviso de atualização podia interceptar o comando de retomada. | Terminais locais Windows de um piloto com perfil privado recebem o diretório existente de dados do Codex. A configuração explícita, WSL e terminais remotos preservam seus ambientes. | O piloto já aberto passou pelo antes e depois com o mesmo layout e o diretório fixado no lançador. O menu de atualização deixou de aparecer. A regressão de ambiente cobre perfil existente, perfil novo e configuração explícita. Passaram 55 testes focados de isolamento, retomada, controlador e interface em xterm e Ghostty. |

A correção é acompanhada neste PR, em draft sobre o #362. O próximo passo é conferir o CI no novo commit. A validação ao vivo aplicou o diretório pelo lançador. Os testes locais exercitaram a mudança no código. [PR #364](https://github.com/jacobaraujo7/remote_pi/pull/364) · [PR #362](https://github.com/jacobaraujo7/remote_pi/pull/362)


## QA do layout estreito do ORC

| Antes | Depois | Verificação |
| --- | --- | --- |
| A lista e o terminal dividiam a largura mesmo quando o painel central ficava estreito. Com 480 px disponíveis, o terminal recebia 284,4 px em xterm e Ghostty. | Em menos de 760 px internos, o terminal fica abaixo da lista ou do grafo e usa toda a largura. Quando a janela volta a ter espaço, o ORC recupera a disposição lateral e as proporções salvas. No desktop, as barras do Cockpit viram painéis sobrepostos quando a aba em foco é um ORC e reservar espaço para ambas deixaria menos de 480 px no centro. | Falhou nos dois renderizadores antes do ajuste. Depois, passou de 284,4 a 480 px nos dois testes de widget. A sequência largo, estreito e largo manteve a mesma view de terminal e o documento. A rodada de interface, painéis e divisores passou 27 testes. |

A validação usou fixtures de PTY e os dois renderizadores. O piloto em uso continuou aberto. O Codex acompanha este ajuste no draft #364, que depende do #362. [PR #364](https://github.com/jacobaraujo7/remote_pi/pull/364) · [PR #362](https://github.com/jacobaraujo7/remote_pi/pull/362)
