/// The Social Graph Engine: one typed network of students, interests,
/// events, squads and communities. Every recommendation in the app reads it,
/// and every meaningful action (attending, squadding up, finishing a quest,
/// exchanging contacts) writes back to it.
library;

import 'dart:collection';

enum NodeKind { student, interest, event, squad, community }

enum EdgeKind {
  /// student -> interest
  likes,

  /// student -> event
  attends,

  /// student -> squad
  memberOf,

  /// student <-> student, after a mutual opt-in exchange
  connected,

  /// student <-> student, completed a quest together
  questedWith,

  /// student -> community
  joined,

  /// event -> event, a cross-event storyline
  unlocks,
}

class GraphNode {
  final String id;
  final NodeKind kind;
  final String label;
  const GraphNode(this.id, this.kind, this.label);
}

class GraphEdge {
  final String a;
  final String b;
  final EdgeKind kind;

  /// Strength 0..1. Repeated shared experiences make an edge stronger.
  double weight;
  final DateTime createdAt;
  GraphEdge(this.a, this.b, this.kind, {this.weight = 1, DateTime? createdAt})
      : createdAt = createdAt ?? DateTime.now();

  String other(String id) => id == a ? b : a;
  bool touches(String id) => a == id || b == id;
}

/// A path between two students that explains why they might click,
/// for example "You both know Riya from Hack Night".
class SocialPath {
  final List<String> nodeIds;
  final List<EdgeKind> kinds;
  const SocialPath(this.nodeIds, this.kinds);
  int get length => kinds.length;
}

class SocialGraph {
  final Map<String, GraphNode> _nodes = {};
  final List<GraphEdge> _edges = [];
  final Map<String, List<GraphEdge>> _adj = {};

  Iterable<GraphNode> get nodes => _nodes.values;
  List<GraphEdge> get edges => List.unmodifiable(_edges);
  GraphNode? node(String id) => _nodes[id];

  void addNode(GraphNode n) {
    _nodes.putIfAbsent(n.id, () => n);
    _adj.putIfAbsent(n.id, () => []);
  }

  /// Adds an edge, or strengthens it if it already exists.
  GraphEdge link(String a, String b, EdgeKind kind, {double weight = 1}) {
    assert(_nodes.containsKey(a) && _nodes.containsKey(b), 'unknown node $a or $b');
    final existing = edgeBetween(a, b, kind);
    if (existing != null) {
      existing.weight = (existing.weight + weight * 0.5).clamp(0, 3).toDouble();
      return existing;
    }
    final e = GraphEdge(a, b, kind, weight: weight);
    _edges.add(e);
    _adj[a]!.add(e);
    _adj[b]!.add(e);
    return e;
  }

  GraphEdge? edgeBetween(String a, String b, [EdgeKind? kind]) {
    for (final e in _adj[a] ?? const <GraphEdge>[]) {
      if (e.touches(b) && (kind == null || e.kind == kind)) return e;
    }
    return null;
  }

  Iterable<GraphEdge> edgesOf(String id, [EdgeKind? kind]) =>
      (_adj[id] ?? const <GraphEdge>[]).where((e) => kind == null || e.kind == kind);

  Iterable<String> neighbours(String id, [EdgeKind? kind]) => edgesOf(id, kind).map((e) => e.other(id));

  /// Students [id] has a direct social tie with (connected or quested).
  Set<String> friendsOf(String id) => {
        ...neighbours(id, EdgeKind.connected),
        ...neighbours(id, EdgeKind.questedWith),
      };

  /// Shortest path between two students through people and events only,
  /// up to [maxDepth] hops. Interests are excluded: "you both like music"
  /// is not a social path.
  SocialPath? pathBetween(String from, String to, {int maxDepth = 3}) {
    if (from == to) return const SocialPath([], []);
    final prev = <String, (String, EdgeKind)>{};
    final depth = <String, int>{from: 0};
    final q = Queue<String>()..add(from);
    while (q.isNotEmpty) {
      final cur = q.removeFirst();
      if ((depth[cur] ?? 0) >= maxDepth) continue;
      for (final e in edgesOf(cur)) {
        final nxt = e.other(cur);
        final kind = _nodes[nxt]?.kind;
        if (kind == NodeKind.interest) continue;
        if (depth.containsKey(nxt)) continue;
        depth[nxt] = depth[cur]! + 1;
        prev[nxt] = (cur, e.kind);
        if (nxt == to) {
          final ids = <String>[to];
          final kinds = <EdgeKind>[];
          var c = to;
          while (c != from) {
            final (p, k) = prev[c]!;
            ids.insert(0, p);
            kinds.insert(0, k);
            c = p;
          }
          return SocialPath(ids, kinds);
        }
        q.add(nxt);
      }
    }
    return null;
  }

  /// Graph proximity 0..1: 1 for direct friends, less for longer paths.
  double proximity(String a, String b) {
    final p = pathBetween(a, b, maxDepth: 4);
    if (p == null) return 0;
    if (p.length == 1 &&
        (p.kinds.first == EdgeKind.connected || p.kinds.first == EdgeKind.questedWith)) {
      return 1;
    }
    return switch (p.length) { 1 => 0.8, 2 => 0.6, 3 => 0.35, _ => 0.15 };
  }

  /// Friends of friends that [id] is not yet tied to, ranked by how many
  /// mutual friends they share. Powers "people you've almost met".
  List<(String, int)> friendsOfFriends(String id) {
    final mine = friendsOf(id);
    final counts = <String, int>{};
    for (final f in mine) {
      for (final ff in friendsOf(f)) {
        if (ff == id || mine.contains(ff)) continue;
        counts[ff] = (counts[ff] ?? 0) + 1;
      }
    }
    final out = counts.entries.map((e) => (e.key, e.value)).toList()
      ..sort((x, y) => y.$2.compareTo(x.$2));
    return out;
  }

  /// Interests liked by people [id] has quested or connected with but not
  /// by [id]. Feeds discovery outside a student's usual bubble.
  Map<String, int> interestsViaFriends(String id) {
    final mine = neighbours(id, EdgeKind.likes).toSet();
    final out = <String, int>{};
    for (final f in friendsOf(id)) {
      for (final i in neighbours(f, EdgeKind.likes)) {
        if (!mine.contains(i)) out[i] = (out[i] ?? 0) + 1;
      }
    }
    return out;
  }

  /// The ego network of [id], up to [hops] away, for drawing.
  ({List<GraphNode> nodes, List<GraphEdge> edges}) egoNetwork(String id, {int hops = 2}) {
    final seen = <String>{id};
    var frontier = <String>{id};
    for (var h = 0; h < hops; h++) {
      final next = <String>{};
      for (final n in frontier) {
        for (final m in neighbours(n)) {
          if (seen.add(m)) next.add(m);
        }
      }
      frontier = next;
    }
    final edges = _edges.where((e) => seen.contains(e.a) && seen.contains(e.b)).toList();
    return (nodes: seen.map((s) => _nodes[s]!).toList(), edges: edges);
  }
}
