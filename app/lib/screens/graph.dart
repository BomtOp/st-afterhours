import 'dart:math' as math;

import 'package:afterhours_engine/afterhours_engine.dart';
import 'package:afterhours_theme/afterhours_theme.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';
import 'event.dart';
import 'shell.dart';

const _kindColor = {
  NodeKind.student: AhColors.cyan,
  NodeKind.interest: AhColors.cardRaised,
  NodeKind.event: AhColors.pink,
  NodeKind.squad: AhColors.purple,
  NodeKind.community: AhColors.orange,
};

class GraphTab extends StatefulWidget {
  const GraphTab({super.key});

  @override
  State<GraphTab> createState() => _GraphTabState();
}

class _GraphTabState extends State<GraphTab> {
  String? _selected;
  bool _showInterests = false;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final g = store.graph;
    final meId = store.me.id;
    final fof = g.friendsOfFriends(meId);
    final sel = _selected == null ? null : g.node(_selected!);
    final path = sel != null && sel.id != meId ? g.pathBetween(meId, sel.id, maxDepth: 4) : null;

    // Second chance: people at an event I went to that I never tied with.
    final mine = store.squad;
    final secondChance = mine == null
        ? <Compatibility>[]
        : store.engine
            .findMyPeople(store.me, mine.event)
            .where((c) =>
                !mine.members.any((m) => m.id == c.other.id) &&
                c.other.id != store.recruitedId &&
                !g.friendsOf(meId).contains(c.other.id))
            .take(2)
            .toList();

    return TabPage(
      title: 'Social graph',
      subtitle: '${g.nodes.where((n) => n.kind == NodeKind.student).length} students · '
          '${g.edges.where((e) => e.kind != EdgeKind.likes).length} ties · '
          '${store.newEdgeKeys.length} new since you joined',
      children: [
        Arrive(
          child: AhCard(
            padding: const EdgeInsets.all(AhSpace.xs),
            child: Column(children: [
              SizedBox(
                height: 420,
                child: _GraphView(
                  store: store,
                  showInterests: _showInterests,
                  selected: _selected,
                  onSelect: (id) => setState(() => _selected = id == _selected ? null : id),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AhSpace.xs, AhSpace.xs, AhSpace.xs, AhSpace.xxs),
                child: Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  for (final k in [NodeKind.student, NodeKind.event, NodeKind.squad, NodeKind.community])
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: _kindColor[k],
                          shape: BoxShape.circle,
                          border: Border.all(color: AhColors.ink, width: 1.2),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(k.name, style: AhText.caption),
                    ]),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 18, height: 4, color: AhColors.lime),
                    const SizedBox(width: 4),
                    Text('new tie', style: AhText.caption),
                  ]),
                  GestureDetector(
                    onTap: () => setState(() => _showInterests = !_showInterests),
                    child: AhPill(_showInterests ? 'Hide interests' : 'Show interests',
                        icon: Icons.interests_rounded, tone: _showInterests ? PillTone.lime : PillTone.neutral),
                  ),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: AhSpace.sm),
        if (sel != null)
          SpeechBubble(
            tail: BubbleTail.none,
            child: Text(
              sel.id == meId
                  ? 'That\'s you. Every event, squad and quest adds ties here.'
                  : path == null
                      ? '${sel.label} isn\'t connected to you yet.'
                      : 'You → ${path.nodeIds.skip(1).map((id) => g.node(id)?.label ?? id).join(' → ')}',
              style: AhText.bodyStrong,
            ),
          )
        else
          Text('Tap a node to see how you\'re connected.', style: AhText.caption),
        const SizedBox(height: AhSpace.lg),
        const SectionHeader('People you\'ve almost met'),
        const SizedBox(height: AhSpace.sm),
        if (fof.isEmpty) ...[
          for (final c in ([
            for (final s in store.engine.students.values)
              if (s.id != meId) store.engine.compatibility(store.me, s),
          ]..sort((a, b) => b.score.compareTo(a.score)))
              .take(4)) ...[
            AhCard(
              padding: const EdgeInsets.all(AhSpace.sm),
              onTap: () => setState(() => _selected = c.other.id),
              child: Row(children: [
                Avatar(c.other, size: 38),
                const SizedBox(width: AhSpace.sm),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.other.name, style: AhText.bodyStrong),
                    Text(
                      c.reasons.isNotEmpty ? c.reasons.first.text : c.other.energy.label,
                      style: AhText.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ]),
                ),
                Text('${c.percent}%', style: AhText.numberM),
              ]),
            ),
            const SizedBox(height: AhSpace.xs),
          ],
        ] else
          for (final (id, n) in fof.take(4)) ...[
            AhCard(
              padding: const EdgeInsets.all(AhSpace.sm),
              onTap: () => setState(() => _selected = id),
              child: Row(children: [
                Avatar(store.who(id), size: 38),
                const SizedBox(width: AhSpace.sm),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(store.who(id).name, style: AhText.bodyStrong),
                    Text('$n mutual ${n == 1 ? 'connection' : 'connections'}', style: AhText.caption),
                  ]),
                ),
                Text('${store.engine.compatibility(store.me, store.who(id)).percent}%', style: AhText.numberM),
              ]),
            ),
            const SizedBox(height: AhSpace.xs),
          ],
        if (secondChance.isNotEmpty) ...[
          const SizedBox(height: AhSpace.lg),
          const SectionHeader('Second chance'),
          const SizedBox(height: AhSpace.xs),
          Text('You were both at ${mine!.event.title} but never met. Wave anonymously; if they wave too, you connect.',
              style: AhText.secondary),
          const SizedBox(height: AhSpace.sm),
          for (final c in secondChance) ...[
            PersonCard(c, event: mine.event),
            const SizedBox(height: AhSpace.sm),
          ],
        ],
        const SizedBox(height: AhSpace.sm),
        AhButton(
          label: 'Find more people',
          icon: Icons.explore_rounded,
          variant: AhButtonVariant.ghost,
          onPressed: () async => shellKey.currentState?.select(Tabs.discover),
        ),
      ],
    );
  }
}

class _GraphView extends StatelessWidget {
  final AppStore store;
  final bool showInterests;
  final String? selected;
  final ValueChanged<String> onSelect;
  const _GraphView({required this.store, required this.showInterests, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight);
      final g = store.graph;
      final ego = g.egoNetwork(store.me.id, hops: 2);
      var nodes = ego.nodes.where((n) => showInterests || n.kind != NodeKind.interest).toList();
      var ids = nodes.map((n) => n.id).toSet();
      var edges = ego.edges.where((e) => ids.contains(e.a) && ids.contains(e.b)).toList();

      // For newly signed-up live accounts whose only ties are interests, show
      // the live campus network around them so the graph is immediately rich & interactive.
      if (nodes.length <= 2) {
        final campusNodes = g.nodes.where((n) => showInterests || n.kind != NodeKind.interest).take(18).toList();
        if (!campusNodes.any((n) => n.id == store.me.id)) {
          final meNode = g.node(store.me.id);
          if (meNode != null) campusNodes.insert(0, meNode);
        }
        nodes = campusNodes;
        ids = nodes.map((n) => n.id).toSet();
        edges = [
          ...g.edges.where((e) => ids.contains(e.a) && ids.contains(e.b)),
          for (final s in store.engine.students.values.where((s) => s.id != store.me.id && ids.contains(s.id)).take(4))
            GraphEdge(store.me.id, s.id, EdgeKind.connected),
        ];
      }

      final pos = _layout(nodes, edges, size, store.me.id);
      return GestureDetector(
        onTapUp: (d) {
          String? best;
          var bestD = 28.0;
          for (final n in nodes) {
            final dd = (pos[n.id]! - d.localPosition).distance;
            if (dd < bestD) {
              bestD = dd;
              best = n.id;
            }
          }
          if (best != null) onSelect(best);
        },
        child: TweenAnimationBuilder<double>(
          key: ValueKey('${nodes.length}-${edges.length}'),
          tween: Tween(begin: 0, end: 1),
          duration: AhMotion.of(context, AhMotion.reveal),
          curve: AhMotion.emphasized,
          builder: (context, t, _) => CustomPaint(
            size: size,
            painter: _GraphPainter(
              nodes: nodes,
              edges: edges,
              pos: pos,
              meId: store.me.id,
              newEdges: store.newEdgeKeys,
              selected: selected,
              t: t,
            ),
          ),
        ),
      );
    });
  }

  /// Fruchterman-Reingold, seeded deterministically so the picture is stable.
  static Map<String, Offset> _layout(List<GraphNode> nodes, List<GraphEdge> edges, Size size, String meId) {
    final rnd = math.Random(7);
    final c = size.center(Offset.zero);
    final pos = <String, Offset>{};
    for (final (i, n) in nodes.indexed) {
      if (n.id == meId) {
        pos[n.id] = c;
        continue;
      }
      final ring = switch (n.kind) {
        NodeKind.student => 0.55,
        NodeKind.event => 0.8,
        NodeKind.squad => 0.3,
        NodeKind.community => 0.7,
        NodeKind.interest => 0.95,
      };
      final a = i * 2.399 + rnd.nextDouble() * 0.3;
      pos[n.id] = c + Offset(math.cos(a) * size.width * 0.45 * ring, math.sin(a) * size.height * 0.45 * ring);
    }
    final area = size.width * size.height;
    final k = math.sqrt(area / math.max(1, nodes.length)) * 0.95;
    var temp = size.width / 8;
    for (var it = 0; it < 160; it++) {
      final disp = {for (final n in nodes) n.id: Offset.zero};
      for (var i = 0; i < nodes.length; i++) {
        for (var j = i + 1; j < nodes.length; j++) {
          final a = nodes[i].id, b = nodes[j].id;
          var d = pos[a]! - pos[b]!;
          var dist = d.distance;
          if (dist < 0.01) {
            d = const Offset(0.1, 0.1);
            dist = 0.14;
          }
          final f = k * k / dist;
          final v = d / dist * f;
          disp[a] = disp[a]! + v;
          disp[b] = disp[b]! - v;
        }
      }
      for (final e in edges) {
        final d = pos[e.a]! - pos[e.b]!;
        final dist = math.max(0.01, d.distance);
        final f = dist * dist / k * (e.kind == EdgeKind.likes ? 0.6 : 1.0);
        final v = d / dist * f;
        disp[e.a] = disp[e.a]! - v;
        disp[e.b] = disp[e.b]! + v;
      }
      for (final n in nodes) {
        if (n.id == meId) continue;
        final d = disp[n.id]!;
        final dist = math.max(0.01, d.distance);
        var p = pos[n.id]! + d / dist * math.min(dist, temp);
        // Gentle pull to centre keeps disconnected bits on screen.
        p = Offset.lerp(p, c, 0.01)!;
        pos[n.id] = Offset(p.dx.clamp(26, size.width - 26), p.dy.clamp(22, size.height - 22));
      }
      temp *= 0.97;
    }
    return pos;
  }
}

class _GraphPainter extends CustomPainter {
  final List<GraphNode> nodes;
  final List<GraphEdge> edges;
  final Map<String, Offset> pos;
  final String meId;
  final Set<String> newEdges;
  final String? selected;
  final double t;
  _GraphPainter({
    required this.nodes,
    required this.edges,
    required this.pos,
    required this.meId,
    required this.newEdges,
    required this.selected,
    required this.t,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    Offset p(String id) => Offset.lerp(c, pos[id]!, t)!;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final e in edges) {
      final isNew = newEdges.contains(AppStore.edgeKey(e.a, e.b, e.kind));
      final strong = e.kind == EdgeKind.connected || e.kind == EdgeKind.questedWith;
      if (isNew) {
        canvas.drawLine(p(e.a), p(e.b), line..color = AhColors.lime..strokeWidth = 7);
      }
      line
        ..color = e.kind == EdgeKind.likes ? AhColors.ink.withValues(alpha: 0.18) : AhColors.ink.withValues(alpha: strong ? 0.9 : 0.4)
        ..strokeWidth = strong ? 2.2 : 1.2;
      canvas.drawLine(p(e.a), p(e.b), line);
    }
    final fill = Paint();
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = AhColors.ink;
    for (final n in nodes) {
      final o = p(n.id);
      final r = n.id == meId
          ? 17.0
          : switch (n.kind) {
              NodeKind.student => 11.0,
              NodeKind.event => 10.0,
              NodeKind.squad => 13.0,
              NodeKind.community => 9.0,
              NodeKind.interest => 5.0,
            };
      fill.color = n.id == meId ? AhColors.lime : _kindColor[n.kind]!;
      if (n.kind == NodeKind.event || n.kind == NodeKind.squad) {
        final rect = Rect.fromCenter(center: o, width: r * 2, height: r * 2);
        final rr = RRect.fromRectAndRadius(rect, const Radius.circular(4));
        canvas.drawRRect(rr.shift(const Offset(2, 2)), Paint()..color = AhColors.ink);
        canvas.drawRRect(rr, fill);
        canvas.drawRRect(rr, stroke..strokeWidth = 2);
      } else {
        canvas.drawCircle(o + const Offset(2, 2), r, Paint()..color = AhColors.ink);
        canvas.drawCircle(o, r, fill);
        canvas.drawCircle(o, r, stroke..strokeWidth = n.kind == NodeKind.interest ? 1 : 2);
      }
      if (n.id == selected) {
        canvas.drawCircle(o, r + 6, stroke..strokeWidth = 2.5);
      }
      if (n.kind != NodeKind.interest || n.id == selected) {
        final tp = TextPainter(
          text: TextSpan(
            text: n.id == meId ? 'You' : n.label,
            style: AhText.caption.copyWith(
                color: AhColors.ink, fontSize: n.kind == NodeKind.student || n.id == meId ? 11.5 : 10),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…',
        )..layout(maxWidth: 90);
        tp.paint(canvas, o + Offset(-tp.width / 2, r + 3));
      }
    }
  }

  @override
  bool shouldRepaint(_GraphPainter old) => true;
}
