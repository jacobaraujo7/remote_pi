import 'dart:math' as math;

import 'package:cockpit/app/cockpit/domain/entities/graph_result.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/app/core/ui/widgets/app_tooltip.dart';
import 'package:cockpit/app/core/ui/widgets/hover_tap.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Cor estável de um label/tipo: hash do nome sobre uma paleta fixa, para o
/// mesmo label ter a mesma cor em qualquer query e tab (como no Neo4j Browser).
Color graphLabelColor(String name, {required bool dark}) {
  const hues = [
    210.0,
    150.0,
    30.0,
    280.0,
    0.0,
    190.0,
    60.0,
    330.0,
    100.0,
    240.0,
  ];
  var h = 0;
  for (final c in name.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  final hue = hues[h % hues.length];
  return HSLColor.fromAHSL(
    1,
    hue,
    dark ? 0.55 : 0.6,
    dark ? 0.52 : 0.46,
  ).toColor();
}

/// View de grafo do resultado Cypher: layout de forças, pan/zoom, arrasto de
/// nó, legenda de labels/tipos e painel de propriedades do item selecionado.
///
/// As posições vivem em [positions] (estado da tab) para sobreviverem ao
/// re-mount; a simulação roda num [Ticker] só enquanto "esquenta" (nova
/// query, nó arrastado) e para sozinha.
class Neo4jGraphView extends StatefulWidget {
  const Neo4jGraphView({
    super.key,
    required this.graph,
    required this.positions,
    required this.selected,
    required this.onSelected,
  });

  final GraphResult graph;
  final Map<Object, Offset> positions;
  final Object? selected;
  final ValueChanged<Object?> onSelected;

  @override
  State<Neo4jGraphView> createState() => _Neo4jGraphViewState();
}

class _Neo4jGraphViewState extends State<Neo4jGraphView>
    with SingleTickerProviderStateMixin {
  static const _radius = 22.0;
  static const _spring = 90.0; // comprimento ideal das arestas
  // Além deste raio a repulsão zera: nós soltos não empurram o grafo inteiro.
  static const _repelRange = _spring * 3;
  static const _gravity = 0.08;

  late final Ticker _ticker;
  double _alpha = 0; // "temperatura" da simulação; 0 = parada
  Size _viewport = Size.zero;
  double _scale = 1;
  Offset _offset = Offset.zero;
  bool _fitted = false;

  // gesto em curso
  Object? _dragNode;
  Offset? _dragStart;
  double _scaleStart = 1;
  Offset _offsetStart = Offset.zero;
  Offset _focalStart = Offset.zero;
  final Map<Object, Offset> _velocity = {};

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    _seed();
  }

  @override
  void didUpdateWidget(covariant Neo4jGraphView old) {
    super.didUpdateWidget(old);
    if (!identical(old.graph, widget.graph)) {
      _seed();
      if (old.graph.nodes.length != widget.graph.nodes.length) _fitted = false;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// Posiciona nós novos num anel em volta do centro dos existentes (ou da
  /// origem) e reaquece a simulação.
  void _seed() {
    final pos = widget.positions;
    final nodes = widget.graph.nodes;
    final known = {for (final n in nodes) n.id};
    pos.removeWhere((id, _) => !known.contains(id));
    final fresh = [
      for (final n in nodes)
        if (!pos.containsKey(n.id)) n,
    ];
    if (fresh.isNotEmpty) {
      var cx = 0.0, cy = 0.0;
      if (pos.isNotEmpty) {
        for (final p in pos.values) {
          cx += p.dx;
          cy += p.dy;
        }
        cx /= pos.length;
        cy /= pos.length;
      }
      final r = _spring * math.sqrt(nodes.length) * 0.6 + _radius;
      final rnd = math.Random(nodes.length);
      for (var i = 0; i < fresh.length; i++) {
        final a = 2 * math.pi * i / fresh.length + rnd.nextDouble() * 0.3;
        pos[fresh[i].id] = Offset(
          cx + r * math.cos(a) + rnd.nextDouble() * 4,
          cy + r * math.sin(a) + rnd.nextDouble() * 4,
        );
      }
      _heat(1);
    } else {
      _heat(0.3);
    }
  }

  void _heat(double alpha) {
    if (widget.graph.nodes.length < 2) return;
    _alpha = math.max(_alpha, alpha);
    if (!_ticker.isActive) _ticker.start();
  }

  void _tick(Duration _) {
    if (_alpha < 0.005) {
      _ticker.stop();
      _alpha = 0;
      return;
    }
    _step();
    _alpha *= 0.96;
    if (!_fitted && _alpha < 0.5) _fit();
    setState(() {});
  }

  /// Um passo de Fruchterman-Reingold com gravidade ao centro e amortecimento.
  void _step() {
    final nodes = widget.graph.nodes;
    final pos = widget.positions;
    final force = <Object, Offset>{for (final n in nodes) n.id: Offset.zero};
    final k = _spring;
    // repulsão entre pares
    for (var i = 0; i < nodes.length; i++) {
      final a = nodes[i].id;
      final pa = pos[a]!;
      for (var j = i + 1; j < nodes.length; j++) {
        final b = nodes[j].id;
        var d = pa - pos[b]!;
        var dist = d.distance;
        if (dist < 1) {
          d = Offset(math.Random(i * 31 + j).nextDouble() - 0.5, 0.5);
          dist = 1;
        }
        if (dist > _repelRange) continue;
        final f = (k * k) / dist;
        final v = d / dist * f;
        force[a] = force[a]! + v;
        force[b] = force[b]! - v;
      }
    }
    // atração nas arestas
    for (final r in widget.graph.relationships) {
      if (r.startId == r.endId) continue;
      final d = pos[r.startId]! - pos[r.endId]!;
      final dist = math.max(d.distance, 1.0);
      final f = (dist * dist) / k;
      final v = d / dist * f;
      force[r.startId] = force[r.startId]! - v;
      force[r.endId] = force[r.endId]! + v;
    }
    // gravidade ao centro + integração
    final maxStep = k * _alpha;
    for (final n in nodes) {
      if (n.id == _dragNode) continue;
      final p = pos[n.id]!;
      var f = force[n.id]! - p * _gravity;
      final mag = f.distance;
      if (mag > maxStep) f = f / mag * maxStep;
      final vel = (_velocity[n.id] ?? Offset.zero) * 0.5 + f * 0.1;
      _velocity[n.id] = vel;
      pos[n.id] = p + vel;
    }
  }

  // ── transformações ──────────────────────────────────────────────────────

  Offset _toScreen(Offset world) => world * _scale + _offset;
  Offset _toWorld(Offset screen) => (screen - _offset) / _scale;

  void _fit() {
    final pos = widget.positions;
    if (pos.isEmpty || _viewport.isEmpty) return;
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    for (final p in pos.values) {
      minX = math.min(minX, p.dx);
      minY = math.min(minY, p.dy);
      maxX = math.max(maxX, p.dx);
      maxY = math.max(maxY, p.dy);
    }
    const pad = _radius * 2 + 24;
    final w = maxX - minX + pad * 2;
    final h = maxY - minY + pad * 2;
    _scale = math
        .min(_viewport.width / w, _viewport.height / h)
        .clamp(0.2, 1.6);
    final center = Offset((minX + maxX) / 2, (minY + maxY) / 2);
    _offset =
        Offset(_viewport.width / 2, _viewport.height / 2) - center * _scale;
    _fitted = true;
  }

  Object? _hitNode(Offset screen) {
    final world = _toWorld(screen);
    final r = _radius + 2 / _scale;
    // último desenhado por cima: percorre de trás pra frente
    for (final n in widget.graph.nodes.reversed) {
      final p = widget.positions[n.id];
      if (p != null && (p - world).distance <= r) return n.id;
    }
    return null;
  }

  GraphRelationship? _hitRelationship(Offset screen) {
    final world = _toWorld(screen);
    final tol = 6 / _scale;
    for (final r in widget.graph.relationships.reversed) {
      final a = widget.positions[r.startId];
      final b = widget.positions[r.endId];
      if (a == null || b == null || r.startId == r.endId) continue;
      final mid = _edgeMid(r, a, b);
      if ((mid - world).distance <= tol * 3) return r;
      if (_segmentDistance(world, a, mid) <= tol ||
          _segmentDistance(world, mid, b) <= tol) {
        return r;
      }
    }
    return null;
  }

  static double _segmentDistance(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (len2 == 0) return (p - a).distance;
    final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / len2).clamp(
      0.0,
      1.0,
    );
    return (p - (a + ab * t)).distance;
  }

  /// Ponto de controle/meio da aresta: arestas paralelas entre o mesmo par
  /// são deslocadas perpendicularmente pelo índice, para não se sobreporem.
  Offset _edgeMid(GraphRelationship r, Offset a, Offset b) {
    final idx = _parallelIndex(r);
    final mid = (a + b) / 2;
    if (idx == 0) return mid;
    final d = b - a;
    final len = math.max(d.distance, 1.0);
    final normal = Offset(-d.dy / len, d.dx / len);
    final sign = idx.isOdd ? 1 : -1;
    return mid + normal * (sign * 18.0 * ((idx + 1) ~/ 2));
  }

  Map<Object, int>? _parallelCache;
  GraphResult? _parallelFor;

  int _parallelIndex(GraphRelationship r) {
    if (!identical(_parallelFor, widget.graph)) {
      _parallelFor = widget.graph;
      final seen = <String, int>{};
      _parallelCache = {};
      for (final e in widget.graph.relationships) {
        final a = '${e.startId}', b = '${e.endId}';
        final key = a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';
        final i = seen[key] ?? 0;
        seen[key] = i + 1;
        _parallelCache![e.id] = i;
      }
    }
    return _parallelCache![r.id] ?? 0;
  }

  // ── gestos ──────────────────────────────────────────────────────────────

  void _onScaleStart(ScaleStartDetails d) {
    _dragNode = _hitNode(d.localFocalPoint);
    _dragStart = d.localFocalPoint;
    _scaleStart = _scale;
    _offsetStart = _offset;
    _focalStart = d.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (_dragNode != null && d.pointerCount <= 1 && d.scale == 1) {
      widget.positions[_dragNode!] = _toWorld(d.localFocalPoint);
      _velocity[_dragNode!] = Offset.zero;
      _heat(0.15);
      setState(() {});
      return;
    }
    setState(() {
      _scale = (_scaleStart * d.scale).clamp(0.1, 4.0);
      // mantém o ponto focal fixo e aplica o pan
      final worldFocal = (_focalStart - _offsetStart) / _scaleStart;
      _offset = d.localFocalPoint - worldFocal * _scale;
      _fitted = true;
    });
  }

  void _onScaleEnd(ScaleEndDetails d) {
    _dragNode = null;
    _dragStart = null;
  }

  void _onTapUp(TapUpDetails d) {
    final id = _hitNode(d.localPosition);
    if (id != null) {
      widget.onSelected(widget.graph.nodes.firstWhere((n) => n.id == id));
      return;
    }
    final rel = _hitRelationship(d.localPosition);
    widget.onSelected(rel);
  }

  void _onPointerSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (e) {
      e as PointerScrollEvent;
      setState(() {
        final factor = math.exp(-e.scrollDelta.dy / 400);
        final next = (_scale * factor).clamp(0.1, 4.0);
        final world = _toWorld(e.localPosition);
        _scale = next;
        _offset = e.localPosition - world * _scale;
        _fitted = true;
      });
    });
  }

  // ── build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tr = context.t.cockpit.dbNeo4jView;
    final graph = widget.graph;
    if (graph.isEmpty) {
      return Center(
        child: Text(
          tr.noGraph,
          style: context.typo.label.copyWith(
            fontSize: 11.5,
            color: colors.text3,
          ),
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _legend(context),
              Expanded(child: _canvas(context)),
            ],
          ),
        ),
        if (widget.selected != null) _details(context),
      ],
    );
  }

  Widget _legend(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final graph = widget.graph;
    final dark = (context.colors.bg.computeLuminance() < 0.5);
    final labelCount = <String, int>{};
    for (final n in graph.nodes) {
      for (final l in n.labels) {
        labelCount[l] = (labelCount[l] ?? 0) + 1;
      }
    }
    final typeCount = <String, int>{};
    for (final r in graph.relationships) {
      typeCount[r.type] = (typeCount[r.type] ?? 0) + 1;
    }
    Widget chip(String text, int count, Color color, {required bool filled}) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: filled ? color : null,
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$text ($count)',
          style: typo.label.copyWith(
            fontSize: 10.5,
            color: filled ? _onColor(color) : color,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final e in labelCount.entries)
            chip(
              e.key,
              e.value,
              graphLabelColor(e.key, dark: dark),
              filled: true,
            ),
          for (final e in typeCount.entries)
            chip(e.key, e.value, colors.text3, filled: false),
        ],
      ),
    );
  }

  Widget _canvas(BuildContext context) {
    final colors = context.colors;
    final tr = context.t.cockpit.dbNeo4jView;
    return LayoutBuilder(
      builder: (context, box) {
        final size = Size(box.maxWidth, box.maxHeight);
        if (size != _viewport) {
          _viewport = size;
          if (!_fitted) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(_fit);
            });
          }
        }
        return Stack(
          children: [
            Positioned.fill(
              child: Listener(
                onPointerSignal: _onPointerSignal,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onScaleStart: _onScaleStart,
                  onScaleUpdate: _onScaleUpdate,
                  onScaleEnd: _onScaleEnd,
                  onTapUp: _onTapUp,
                  child: ClipRect(
                    child: CustomPaint(
                      painter: _GraphPainter(
                        graph: widget.graph,
                        positions: widget.positions,
                        selected: widget.selected,
                        scale: _scale,
                        offset: _offset,
                        colors: colors,
                        mono: context.typo.mono,
                        dark: (context.colors.bg.computeLuminance() < 0.5),
                        parallelIndex: _parallelIndex,
                        edgeMid: _edgeMid,
                      ),
                      size: size,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: AppTooltip(
                message: tr.fit,
                child: HoverTap(
                  onTap: () => setState(_fit),
                  color: colors.panel2,
                  borderRadius: const BorderRadius.all(Radius.circular(4)),
                  padding: const EdgeInsets.all(5),
                  child: Icon(
                    Icons.fit_screen_outlined,
                    size: 14,
                    color: colors.text3,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _details(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final tr = context.t.cockpit.dbNeo4jView;
    final sel = widget.selected;
    final dark = (context.colors.bg.computeLuminance() < 0.5);
    final String title;
    final List<Widget> chips;
    final Map<String, Object?> props;
    if (sel is GraphNode) {
      title = '${tr.node} · ${tr.idLabel} ${sel.id}';
      chips = [
        for (final l in sel.labels)
          _chip(context, l, graphLabelColor(l, dark: dark), filled: true),
      ];
      props = sel.properties;
    } else if (sel is GraphRelationship) {
      title = '${tr.relationship} · ${tr.idLabel} ${sel.id}';
      chips = [
        _chip(context, sel.type, colors.text3, filled: false),
        Text(
          '${sel.startId} → ${sel.endId}',
          style: typo.mono.copyWith(fontSize: 10.5, color: colors.text4),
        ),
      ];
      props = sel.properties;
    } else {
      return const SizedBox.shrink();
    }
    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: colors.panel,
        border: Border(left: BorderSide(color: colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 30,
            padding: const EdgeInsets.only(left: 10, right: 4),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: typo.label.copyWith(
                      fontSize: 11,
                      color: colors.text2,
                    ),
                  ),
                ),
                HoverTap(
                  onTap: () => widget.onSelected(null),
                  borderRadius: const BorderRadius.all(Radius.circular(4)),
                  padding: const EdgeInsets.all(4),
                  child: Icon(Icons.close, size: 13, color: colors.text4),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: chips,
            ),
          ),
          Expanded(
            child: props.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      tr.noProperties,
                      style: typo.label.copyWith(
                        fontSize: 11,
                        color: colors.text4,
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
                    children: [
                      for (final e in props.entries)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.key,
                                style: typo.label.copyWith(
                                  fontSize: 10,
                                  color: colors.text4,
                                ),
                              ),
                              SelectableText(
                                _valueText(e.value),
                                style: typo.mono.copyWith(
                                  fontSize: 11,
                                  color: colors.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  static String _valueText(Object? v) {
    if (v is Map && v[r'$type'] is String) {
      final inner = v['value'] ?? v['iso'] ?? v['text'];
      if (inner != null) return '$inner';
    }
    return '$v';
  }

  Widget _chip(
    BuildContext context,
    String text,
    Color color, {
    required bool filled,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: filled ? color : null,
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: context.typo.label.copyWith(
          fontSize: 10.5,
          color: filled ? _onColor(color) : color,
        ),
      ),
    );
  }
}

Color _onColor(Color bg) => bg.computeLuminance() > 0.5
    ? const Color(0xFF111111)
    : const Color(0xFFFFFFFF);

class _GraphPainter extends CustomPainter {
  _GraphPainter({
    required this.graph,
    required this.positions,
    required this.selected,
    required this.scale,
    required this.offset,
    required this.colors,
    required this.mono,
    required this.dark,
    required this.parallelIndex,
    required this.edgeMid,
  });

  final GraphResult graph;
  final Map<Object, Offset> positions;
  final Object? selected;
  final double scale;
  final Offset offset;
  final AppColors colors;
  final TextStyle mono;
  final bool dark;
  final int Function(GraphRelationship) parallelIndex;
  final Offset Function(GraphRelationship, Offset, Offset) edgeMid;

  static const _radius = _Neo4jGraphViewState._radius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.scale(scale);
    final edgePaint = Paint()
      ..color = colors.text4
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final selEdge = Paint()
      ..color = colors.accent
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    final selectedId = switch (selected) {
      GraphNode n => n.id,
      _ => null,
    };
    final selectedRel = selected is GraphRelationship
        ? (selected as GraphRelationship).id
        : null;

    for (final r in graph.relationships) {
      final a = positions[r.startId];
      final b = positions[r.endId];
      if (a == null || b == null) continue;
      final paint = r.id == selectedRel ? selEdge : edgePaint;
      if (r.startId == r.endId) {
        _paintLoop(canvas, a, r, paint);
        continue;
      }
      final mid = edgeMid(r, a, b);
      final path = Path()..moveTo(a.dx, a.dy);
      final control = mid * 2 - (a + b) / 2;
      path.quadraticBezierTo(control.dx, control.dy, b.dx, b.dy);
      canvas.drawPath(path, paint);
      // seta encostando na borda do nó de destino
      final dir = b - control;
      final len = math.max(dir.distance, 1.0);
      final u = dir / len;
      final tip = b - u * _radius;
      _arrow(canvas, tip, u, paint);
      _edgeLabel(canvas, r.type, mid, paint.color);
    }

    final captionStyle = mono.copyWith(fontSize: 9.5);
    for (final n in graph.nodes) {
      final p = positions[n.id];
      if (p == null) continue;
      final color = n.labels.isEmpty
          ? colors.text3
          : graphLabelColor(n.labels.first, dark: dark);
      canvas.drawCircle(p, _radius, Paint()..color = color);
      canvas.drawCircle(
        p,
        _radius,
        Paint()
          ..color = n.id == selectedId
              ? colors.accent
              : color.withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = n.id == selectedId ? 3 : 1.5,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: n.caption,
          style: captionStyle.copyWith(color: _onColor(color)),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 2,
        ellipsis: '…',
        textAlign: TextAlign.center,
      )..layout(maxWidth: _radius * 2 - 8);
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }
    canvas.restore();
  }

  void _paintLoop(Canvas canvas, Offset p, GraphRelationship r, Paint paint) {
    final i = parallelIndex(r);
    final rr = 14.0 + i * 6;
    final c = p + Offset(0, -_radius - rr + 4);
    canvas.drawCircle(c, rr, paint);
    _edgeLabel(canvas, r.type, c + Offset(0, -rr), paint.color);
  }

  void _arrow(Canvas canvas, Offset tip, Offset u, Paint paint) {
    const s = 7.0;
    final n = Offset(-u.dy, u.dx);
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(
        tip.dx - u.dx * s + n.dx * s * 0.5,
        tip.dy - u.dy * s + n.dy * s * 0.5,
      )
      ..lineTo(
        tip.dx - u.dx * s - n.dx * s * 0.5,
        tip.dy - u.dy * s - n.dy * s * 0.5,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = paint.color);
  }

  void _edgeLabel(Canvas canvas, String text, Offset at, Color color) {
    if (text.isEmpty) return;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: mono.copyWith(fontSize: 8.5, color: color),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 120);
    final rect = Rect.fromCenter(
      center: at,
      width: tp.width + 8,
      height: tp.height + 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(3)),
      Paint()..color = colors.panel,
    );
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _GraphPainter old) => true;
}
