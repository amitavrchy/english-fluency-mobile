import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the learner has done, kept on the phone (same idea as the web app's local learner store).
class LearnerState {
  const LearnerState({
    this.missionId,
    this.missionDate,
    this.doneSteps = const {},
    this.savedWords = const {},
    this.finishedStories = const {},
    this.grammarScores = const {},
    this.callsDone = const {},
    this.activeDays = const {},
  });

  factory LearnerState.fromJson(Map<String, dynamic> json) => LearnerState(
    missionId: json['missionId'] as String?,
    missionDate: json['missionDate'] == null ? null : DateTime.tryParse(json['missionDate'] as String),
    doneSteps: {...(json['doneSteps'] as List? ?? const []).whereType<String>()},
    savedWords: {...(json['savedWords'] as List? ?? const []).whereType<String>()},
    finishedStories: Map<String, int>.from(json['finishedStories'] as Map? ?? const {}),
    grammarScores: Map<String, int>.from(json['grammarScores'] as Map? ?? const {}),
    callsDone: Map<String, int>.from(json['callsDone'] as Map? ?? const {}),
    activeDays: {...(json['activeDays'] as List? ?? const []).whereType<String>()},
  );

  final String? missionId;
  final DateTime? missionDate;
  final Set<String> doneSteps;
  final Set<String> savedWords;

  /// Story id → quiz score.
  final Map<String, int> finishedStories;

  /// Grammar lesson slug → quiz score.
  final Map<String, int> grammarScores;

  /// Practice call id → times completed.
  final Map<String, int> callsDone;

  /// Days with any practice, as yyyy-mm-dd.
  final Set<String> activeDays;

  Map<String, dynamic> toJson() => {
    'missionId': missionId,
    'missionDate': missionDate?.toIso8601String(),
    'doneSteps': doneSteps.toList(),
    'savedWords': savedWords.toList(),
    'finishedStories': finishedStories,
    'grammarScores': grammarScores,
    'callsDone': callsDone,
    'activeDays': activeDays.toList(),
  };

  LearnerState copyWith({
    String? missionId,
    DateTime? missionDate,
    Set<String>? doneSteps,
    Set<String>? savedWords,
    Map<String, int>? finishedStories,
    Map<String, int>? grammarScores,
    Map<String, int>? callsDone,
    Set<String>? activeDays,
  }) => LearnerState(
    missionId: missionId ?? this.missionId,
    missionDate: missionDate ?? this.missionDate,
    doneSteps: doneSteps ?? this.doneSteps,
    savedWords: savedWords ?? this.savedWords,
    finishedStories: finishedStories ?? this.finishedStories,
    grammarScores: grammarScores ?? this.grammarScores,
    callsDone: callsDone ?? this.callsDone,
    activeDays: activeDays ?? this.activeDays,
  );
}

String dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

/// Consecutive active days ending today (or yesterday, so a streak survives until tonight).
int currentStreak(Set<String> activeDays, DateTime today) {
  var day = DateTime(today.year, today.month, today.day);
  if (!activeDays.contains(dayKey(day))) day = day.subtract(const Duration(days: 1));
  var streak = 0;
  while (activeDays.contains(dayKey(day))) {
    streak++;
    day = day.subtract(const Duration(days: 1));
  }
  return streak;
}

/// Days left until the mission date, never negative.
int daysLeft(DateTime date, DateTime today) {
  final a = DateTime(today.year, today.month, today.day);
  final b = DateTime(date.year, date.month, date.day);
  final diff = b.difference(a).inDays;
  return diff < 0 ? 0 : diff;
}

const _storageKey = 'bolo.learner.v1';

class LearnerNotifier extends Notifier<LearnerState> {
  SharedPreferences? _prefs;

  @override
  LearnerState build() {
    _load();
    return const LearnerState();
  }

  Future<void> _load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_storageKey);
    if (raw == null) return;
    try {
      state = LearnerState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // Corrupt or old data: start fresh rather than crash.
    }
  }

  void _save(LearnerState next, {bool active = true}) {
    state = active ? next.copyWith(activeDays: {...next.activeDays, dayKey(DateTime.now())}) : next;
    _prefs?.setString(_storageKey, jsonEncode(state.toJson()));
  }

  void setMission(String id, DateTime date) =>
      _save(state.copyWith(missionId: id, missionDate: date, doneSteps: id == state.missionId ? state.doneSteps : {}), active: false);

  void toggleStep(String stepId) {
    final steps = {...state.doneSteps};
    steps.contains(stepId) ? steps.remove(stepId) : steps.add(stepId);
    _save(state.copyWith(doneSteps: steps));
  }

  void toggleWord(String wordId) {
    final words = {...state.savedWords};
    words.contains(wordId) ? words.remove(wordId) : words.add(wordId);
    _save(state.copyWith(savedWords: words), active: false);
  }

  void finishStory(String storyId, int score, Iterable<String> wordIds) =>
      _save(state.copyWith(finishedStories: {...state.finishedStories, storyId: score}, savedWords: {...state.savedWords, ...wordIds}));

  void finishGrammar(String slug, int score) => _save(state.copyWith(grammarScores: {...state.grammarScores, slug: score}));

  void finishCall(String id) => _save(state.copyWith(callsDone: {...state.callsDone, id: (state.callsDone[id] ?? 0) + 1}));
}

final learnerProvider = NotifierProvider<LearnerNotifier, LearnerState>(LearnerNotifier.new);
