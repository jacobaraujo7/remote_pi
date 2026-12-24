# Janelas de painéis

No desktop, arraste uma aba da área central para fora da janela e solte. O menu de contexto também oferece **Desacoplar aba**. Cada janela usa as decorações do sistema. A posição inicial segue o gerenciador de janelas. A referência na barra de abas permite localizar a janela ou reintegrá-la. Quando há outra aba disponível, o painel principal passa a exibi-la.

**Reintegrar ao Cockpit** seleciona o workspace ou worktree proprietário e a posição atual da aba no layout. **Fechar** e o botão de fechar do sistema seguem o fluxo normal da aba, inclusive a confirmação de alterações pendentes. Encerrar o Cockpit encerra as janelas vinculadas. Na próxima execução, o layout volta com as abas acopladas.

## Arquitetura e suporte do Flutter

A [API pública ViewAnchor](https://api.flutter.dev/flutter/widgets/ViewAnchor-class.html) permite que a nova view herde os serviços e o tema da árvore original. Cada janela recebe seu próprio Navigator, foco e métricas de tela. Como o ViewAnchor cria uma LookupBoundary, cada janela fornece um Material local para os campos do editor e uma TapRegionSurface para tratar cliques fora deles. O mesmo engine e o mesmo isolate continuam donos das sessões, PTYs e controladores. O host de cada projeto fica acima do Offstage que oculta o workspace inativo. As barras laterais ficam fora dele.

A [iniciativa de múltiplas janelas](https://github.com/flutter/flutter/issues/30701) inclui implementações para os três desktops. No SDK 3.50.4, [WindowController](https://github.com/flutter/flutter/blob/3.50.4/packages/flutter/lib/src/widgets/_window.dart) ainda é interno, experimental e sujeito a mudanças inclusive em patches. A equipe Flutter desaconselha seu uso em produção. O adaptador `NativePaneWindow` habilita o recurso sob demanda dentro do processo e concentra os imports internos. A versão mínima acompanha o SDK 3.50 já usado no CI. Revalidar o adaptador e os runners a cada atualização do Flutter.

O fluxo existente de documentos avulsos usa outro engine ou processo. Transferir por essa via exigiria reconstruir editores e páginas web e criar uma ponte para os PTYs. Esse fluxo continua acessível separadamente para arquivos.

## Ciclo de vida

- A árvore de splits continua contendo os IDs das abas. Uma GlobalKey por aba move o corpo entre as views no mesmo frame. O destino é resolvido pelo ID atual, inclusive após reordenação. Previews são fixados para impedir que a próxima abertura sobrescreva uma janela.
- O flterm invalida a conexão visual ao desativar a view. No frame anterior à transferência, apenas a superfície de renderização Ghostty libera essa conexão. A sessão e os controladores permanecem vivos. O xterm acompanha o restante do corpo.
- A remoção externa de uma aba, o fim do processo ou o fechamento do workspace também removem a janela. A superfície nativa é destruída após a retirada da view da árvore.
- No macOS o runner prepara o engine para várias views antes de iniciar o Dart e preserva a view implícita dos plugins. A WebView continua usando o mesmo objeto do AppKit. No Windows a janela usa o controlador Win32 do Flutter e o WebView2 existente. O teste de desktop verifica uma edição no DOM nas duas plataformas.
- No Linux a integração GTK libera o contexto gráfico antes de criar ou destruir views e devolve o EGL à thread de rasterização. O Cockpit já delega a navegação ao navegador externo nessa plataforma. O recurso se aplica aos tipos de painel disponíveis no Linux.

## Validação

Execute na pasta `cockpit`. No Linux, se houver uma sessão de depuração ativa neste worktree, execute o teste com janelas nativas em outro worktree ou encerre a sessão antes de iniciar o segundo `flutter run`. A compilação do mesmo modo substitui a pasta `flutter_assets` do bundle e o processo anterior mantém uma referência à pasta removida. Se o hot restart falhar ao carregar `AssetManifest.bin`, encerre a sessão com `q` e inicie `flutter run -d linux` novamente. O teste de widgets usa uma pasta de assets separada.

```sh
flutter test test/ui/pane_window_host_test.dart
flutter run -d linux -t tool/pane_window_smoke.dart
```

Para testar os outros desktops, substitua `linux` por `macos` ou `windows`. O teste abre duas janelas temporárias, checa a identidade dos widgets e a contagem de views e encerra sem carregar workspaces. No Linux, execute em X11 e Wayland quando disponíveis.

Em hardware com dois monitores, confira também a mudança de escala, redimensionamento, maximização, minimização e digitação com acentos. Mantenha um terminal produzindo saída, mude de worktree na janela principal e reintegre a aba. Confira o histórico, o processo e o split de destino. Em um editor com alterações, cancele o fechamento nativo antes de testar salvar e fechar.
