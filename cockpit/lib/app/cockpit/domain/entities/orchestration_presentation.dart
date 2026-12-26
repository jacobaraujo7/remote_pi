/// Local presentation of one dockable document; never changes the outer dock.
class OrchestrationPresentation {
  const OrchestrationPresentation({
    this.selectedBoxId,
    this.boxOrder = const [],
    this.inspectorOpen = false,
    this.boxesTerminalFraction = .6,
    this.terminalBesideOverview = true,
    this.sideTerminalFraction = .5,
  });
  final String? selectedBoxId;
  final List<String> boxOrder;
  final bool inspectorOpen;
  final double boxesTerminalFraction;
  final bool terminalBesideOverview;
  final double sideTerminalFraction;

  OrchestrationPresentation copyWith({
    String? selectedBoxId,
    bool clearSelection = false,
    List<String>? boxOrder,
    bool? inspectorOpen,
    double? boxesTerminalFraction,
    bool? terminalBesideOverview,
    double? sideTerminalFraction,
  }) => OrchestrationPresentation(
    selectedBoxId: clearSelection ? null : selectedBoxId ?? this.selectedBoxId,
    boxOrder: boxOrder == null ? this.boxOrder : List.unmodifiable(boxOrder),
    inspectorOpen: inspectorOpen ?? this.inspectorOpen,
    boxesTerminalFraction: boxesTerminalFraction ?? this.boxesTerminalFraction,
    terminalBesideOverview:
        terminalBesideOverview ?? this.terminalBesideOverview,
    sideTerminalFraction: sideTerminalFraction ?? this.sideTerminalFraction,
  );
  Map<String, Object?> toJson() => {
    'selectedBoxId': selectedBoxId,
    'boxOrder': boxOrder,
    'inspectorOpen': inspectorOpen,
    'boxesTerminalFraction': boxesTerminalFraction,
    'terminalBesideOverview': terminalBesideOverview,
    'sideTerminalFraction': sideTerminalFraction,
  };
  factory OrchestrationPresentation.fromJson(Object? raw) {
    if (raw is! Map) return const OrchestrationPresentation();
    double fraction(String key, double fallback) {
      final value = raw[key];
      return value is num && value.isFinite
          ? value.toDouble().clamp(.15, .85)
          : fallback;
    }

    return OrchestrationPresentation(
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
      terminalBesideOverview: raw['terminalBesideOverview'] != false,
      sideTerminalFraction: fraction('sideTerminalFraction', .5),
    );
  }
}
