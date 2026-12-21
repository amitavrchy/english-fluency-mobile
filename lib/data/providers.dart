import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'content_repository.dart';
import 'auth.dart';
import '../app/config.dart';
import 'models.dart';

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => AppConfig.demoContent
      ? AssetContentRepository()
      : ApiContentRepository(AppConfig.apiUrl, token: ref.watch(authProvider).value?.token),
);

final missionsProvider = FutureProvider<List<Mission>>((ref) => ref.watch(contentRepositoryProvider).missions());
final phrasesProvider = FutureProvider<List<Phrase>>((ref) => ref.watch(contentRepositoryProvider).phrases());
final rehearsalsProvider = FutureProvider<List<Rehearsal>>((ref) => ref.watch(contentRepositoryProvider).rehearsals());
final fixesProvider = FutureProvider<List<Fix>>((ref) => ref.watch(contentRepositoryProvider).fixes());
final storiesProvider = FutureProvider<List<Story>>((ref) => ref.watch(contentRepositoryProvider).stories());
final storySeriesProvider = FutureProvider<List<StorySeries>>((ref) => ref.watch(contentRepositoryProvider).storySeries());
final wordsProvider = FutureProvider<List<Word>>((ref) => ref.watch(contentRepositoryProvider).words());
final grammarLessonsProvider = FutureProvider<List<GrammarLesson>>((ref) => ref.watch(contentRepositoryProvider).grammarLessons());
final soundPairsProvider = FutureProvider<List<SoundPair>>((ref) => ref.watch(contentRepositoryProvider).soundPairs());

/// Words by id, for story readers and mission word lists.
final wordIndexProvider = FutureProvider<Map<String, Word>>((ref) async {
  final words = await ref.watch(wordsProvider.future);
  return {for (final word in words) word.id: word};
});

/// The A1–C2 filter, shared by every list so the learner picks it once. Null shows all levels.
class LevelFilter extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? level) => state = level;
}

final levelFilterProvider = NotifierProvider<LevelFilter, String?>(LevelFilter.new);

final storyDetailProvider = FutureProvider.family<Story?, String>((ref, id) => ref.watch(contentRepositoryProvider).storyById(id));
final rehearsalDetailProvider = FutureProvider.family<Rehearsal?, String>(
  (ref, id) => ref.watch(contentRepositoryProvider).rehearsalById(id),
);
final grammarDetailProvider = FutureProvider.family<GrammarLesson?, String>(
  (ref, slug) => ref.watch(contentRepositoryProvider).grammarLessonBySlug(slug),
);
