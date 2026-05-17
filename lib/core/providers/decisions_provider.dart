import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/decision_model.dart';

export '../models/decision_model.dart';

// ---------------------------------------------------------------------------
// State (decisions list + active filter)
// ---------------------------------------------------------------------------
class DecisionsState {
  const DecisionsState({
    this.decisions = const [],
    this.filter = 'All',
  });

  final List<Decision> decisions;
  final String filter;

  List<Decision> get filtered {
    if (filter == 'All') return decisions;
    final resultMap = {
      'Good': DecisionResult.good,
      'Regret': DecisionResult.regret,
      'Pending': DecisionResult.pending,
    };
    if (resultMap.containsKey(filter)) {
      return decisions.where((d) => d.result == resultMap[filter]).toList();
    }
    // Category filter
    return decisions.where((d) => d.category == filter).toList();
  }

  int get goodCount =>
      decisions.where((d) => d.result == DecisionResult.good).length;
  int get regretCount =>
      decisions.where((d) => d.result == DecisionResult.regret).length;
  int get pendingCount =>
      decisions.where((d) => d.result == DecisionResult.pending).length;

  DecisionsState copyWith({List<Decision>? decisions, String? filter}) {
    return DecisionsState(
      decisions: decisions ?? this.decisions,
      filter: filter ?? this.filter,
    );
  }
}

// ---------------------------------------------------------------------------
// Notifier
// ---------------------------------------------------------------------------
class DecisionsNotifier extends StateNotifier<DecisionsState> {
  DecisionsNotifier() : super(const DecisionsState()) {
    loadDecisions();
  }

  static const _kKey = 'decisions_v2';

  Future<void> loadDecisions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kKey);
    if (raw == null) return;
    final list = (jsonDecode(raw) as List<dynamic>)
        .map((e) => Decision.fromJson(e as Map<String, dynamic>))
        .toList();
    state = state.copyWith(decisions: list);
  }

  Future<void> addDecision(
    String title,
    String category, {
    String? aiAdvice,
  }) async {
    final d = Decision(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      category: category,
      result: DecisionResult.pending,
      createdAt: DateTime.now(),
      aiAdvice: aiAdvice,
    );
    final updated = [d, ...state.decisions];
    state = state.copyWith(decisions: updated);
    await _save(updated);
  }

  Future<void> updateOutcome(String id, String outcome) async {
    final updated = [
      for (final d in state.decisions)
        if (d.id == id) d.copyWith(outcome: outcome) else d,
    ];
    state = state.copyWith(decisions: updated);
    await _save(updated);
  }

  Future<void> updateResult(String id, DecisionResult result) async {
    final updated = [
      for (final d in state.decisions)
        if (d.id == id) d.copyWith(result: result, resolvedAt: DateTime.now()) else d,
    ];
    state = state.copyWith(decisions: updated);
    await _save(updated);
  }

  Future<void> updateAiAdvice(String id, String advice) async {
    final updated = [
      for (final d in state.decisions)
        if (d.id == id) d.copyWith(aiAdvice: advice) else d,
    ];
    state = state.copyWith(decisions: updated);
    await _save(updated);
  }

  Future<void> deleteDecision(String id) async {
    final updated = state.decisions.where((d) => d.id != id).toList();
    state = state.copyWith(decisions: updated);
    await _save(updated);
  }

  Future<void> restoreDecision(Decision decision) async {
    final updated = [decision, ...state.decisions]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    state = state.copyWith(decisions: updated);
    await _save(updated);
  }

  void setFilter(String filter) => state = state.copyWith(filter: filter);

  Map<String, dynamic> getInsightData() {
    final decisions = state.decisions;
    final good = decisions.where((d) => d.result == DecisionResult.good).toList();
    final regret = decisions.where((d) => d.result == DecisionResult.regret).toList();
    final pending = decisions.where((d) => d.result == DecisionResult.pending).toList();

    final catCount = <String, int>{};
    for (final d in decisions) {
      catCount[d.category] = (catCount[d.category] ?? 0) + 1;
    }
    final topCategory = catCount.isEmpty
        ? 'none'
        : catCount.entries.reduce((a, b) => a.value > b.value ? a : b).key;

    return {
      'totalDecisions': decisions.length,
      'goodCount': good.length,
      'regretCount': regret.length,
      'pendingCount': pending.length,
      'topCategory': topCategory,
      'goodDecisionTitles': good.take(3).map((d) => d.title).toList(),
      'regretDecisionTitles': regret.take(3).map((d) => d.title).toList(),
    };
  }

  Future<void> _save(List<Decision> decisions) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kKey,
      jsonEncode(decisions.map((d) => d.toJson()).toList()),
    );
  }
}

// ---------------------------------------------------------------------------
// Provider
// ---------------------------------------------------------------------------
final decisionsProvider =
    StateNotifierProvider<DecisionsNotifier, DecisionsState>(
  (ref) => DecisionsNotifier(),
);
