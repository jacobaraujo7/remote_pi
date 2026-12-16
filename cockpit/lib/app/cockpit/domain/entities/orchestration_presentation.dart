enum OrchestrationViewMode { boxes, graph }

/// Local presentation of one dockable document; never changes the outer dock.
class OrchestrationPresentation {
  const OrchestrationPresentation({
    this.mode = OrchestrationViewMode.boxes,
    this.selectedBoxId,
    this.boxOrder = const [],
    this.inspectorOpen = false,
    this.inspectorWidth = 340,
    this.boxesTerminalFraction = .6,
    this.graphTerminalFraction = .35,
    this.terminalBesideOverview = false,
    this.terminalBesideList = true,
    this.sideTerminalFraction = .6,
  });
  final OrchestrationViewMode mode;
  final String? selectedBoxId;
  final List<String> boxOrder;
  final bool inspectorOpen;
  final double inspectorWidth;
  final double boxesTerminalFraction;
  final double graphTerminalFraction;
  final bool terminalBesideOverview;
  final bool terminalBesideList;
  bool get prefersSideTerminal => mode == OrchestrationViewMode.boxes
      ? terminalBesideList
      : terminalBesideOverview;
  final double sideTerminalFraction;
  double get terminalFraction => mode == OrchestrationViewMode.boxes
      ? boxesTerminalFraction
      : graphTerminalFraction;

  /// [clearSelection] hides the terminal and removes the highlight; passing
  /// [selectedBoxId] keeps the previous selection when null.
  OrchestrationPresentation copyWith({
    OrchestrationViewMode? mode,
    String? selectedBoxId,
    bool clearSelection = false,
    List<String>? boxOrder,
    bool? inspectorOpen,
    double? inspectorWidth,
    double? boxesTerminalFraction,
    double? graphTerminalFraction,
    bool? terminalBesideOverview,
    bool? terminalBesideList,
    double? sideTerminalFraction,
  }) => OrchestrationPresentation(
    mode: mode ?? this.mode,
    selectedBoxId: clearSelection ? null : selectedBoxId ?? this.selectedBoxId,
    boxOrder: boxOrder == null ? this.boxOrder : List.unmodifiable(boxOrder),
    inspectorOpen: inspectorOpen ?? this.inspectorOpen,
    inspectorWidth: inspectorWidth ?? this.inspectorWidth,
    boxesTerminalFraction: boxesTerminalFraction ?? this.boxesTerminalFraction,
    graphTerminalFraction: graphTerminalFraction ?? this.graphTerminalFraction,
    terminalBesideOverview:
        terminalBesideOverview ?? this.terminalBesideOverview,
    terminalBesideList: terminalBesideList ?? this.terminalBesideList,
    sideTerminalFraction: sideTerminalFraction ?? this.sideTerminalFraction,
  );
  Map<String, Object?> toJson() => {
    'mode': mode.name,
    'selectedBoxId': selectedBoxId,
    'boxOrder': boxOrder,
    'inspectorOpen': inspectorOpen,
    'inspectorWidth': inspectorWidth,
    'boxesTerminalFraction': boxesTerminalFraction,
    'graphTerminalFraction': graphTerminalFraction,
    'terminalBesideOverview': terminalBesideOverview,
    'terminalBesideList': terminalBesideList,
    'sideTerminalFraction': sideTerminalFraction,
  };
  factory OrchestrationPresentation.fromJson(Object? raw) {
    if (raw is! Map) return const OrchestrationPresentation();
    final width = raw['inspectorWidth'];
    double fraction(String key, double fallback) {
      final value = raw[key];
      return value is num && value.isFinite
          ? value.toDouble().clamp(.15, .85)
          : fallback;
    }

    return OrchestrationPresentation(
      mode: raw['mode'] == 'graph'
          ? OrchestrationViewMode.graph
          : OrchestrationViewMode.boxes,
      selectedBoxId: raw['selectedBoxId'] is String
          ? raw['selectedBoxId']
          : null,
      boxOrder: raw['boxOrder'] is List
          ? List.unmodifiable(
              (raw['boxOrder'] as List).whereType<String>().toSet(),
            )
          : const [],
      inspectorOpen: raw['inspectorOpen'] == true,
      boxesTerminalFraction: fraction('boxesTerminalFraction', .6),
      graphTerminalFraction: fraction('graphTerminalFraction', .35),
      terminalBesideOverview: raw['terminalBesideOverview'] == true,
      terminalBesideList: raw['terminalBesideList'] != false,
      sideTerminalFraction: fraction('sideTerminalFraction', .6),
      inspectorWidth: width is num && width.isFinite
          ? width.toDouble().clamp(280, 520)
          : 340,
    );
  }
}
