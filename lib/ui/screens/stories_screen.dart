import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../state/learner.dart';
import '../widgets/common.dart';

/// গল্পে শব্দ: the story library by series, plus single everyday stories.
class StoriesScreen extends ConsumerWidget {
  const StoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(levelFilterProvider);
    final learner = ref.watch(learnerProvider);
    final stories = ref.watch(storiesProvider);
    final series = ref.watch(storySeriesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('গল্পে শব্দ  Stories')),
      body: AsyncView(
        value: stories,
        builder: (allStories) => AsyncView(
          value: series,
          builder: (allSeries) {
            final shelves = allSeries.where((s) => level == null || s.level == level).toList();
            final everyday = allStories.where((s) => s.series == null && (level == null || s.level == level)).toList();
            final finished = allStories.where((s) => learner.finishedStories.containsKey(s.id)).length;
            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Text(
                    'Bangla stories with English words woven in. Tap a word to see its meaning. ${bnDigits(finished)}/${bnDigits(allStories.length)} read.',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
                LevelChips(counts: levelCounts(allStories.map((s) => s.level))),
                if (shelves.isNotEmpty) const SectionHeader('Story library', subtitle: 'Series of chapters with the same characters'),
                for (final shelf in shelves)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Card(
                      child: shelf.locked
                          ? ListTile(
                              title: Text(shelf.bnTitle),
                              subtitle: Text(shelf.title),
                              trailing: const Icon(Icons.lock_outline),
                              onTap: () => showProUnlockSheet(context),
                            )
                          : ExpansionTile(
                              shape: const Border(),
                              title: Text(shelf.bnTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                              subtitle: Text('${shelf.title}. ${shelf.level}, ${shelf.theme}, ${shelf.wordCount} words'),
                              children: [
                                for (final id in shelf.storyIds)
                                  if (allStories.where((s) => s.id == id).firstOrNull case final Story story)
                                    ListTile(
                                      leading: CircleAvatar(
                                        radius: 14,
                                        backgroundColor: learner.finishedStories.containsKey(story.id)
                                            ? BoloColors.leaf
                                            : Theme.of(context).colorScheme.outlineVariant,
                                        child: learner.finishedStories.containsKey(story.id)
                                            ? const Icon(Icons.check, size: 16, color: Colors.white)
                                            : Text(
                                                '${story.series?.chapter ?? ''}',
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: BoloColors.ink),
                                              ),
                                      ),
                                      title: Text(story.bnTitle),
                                      subtitle: Text(story.title),
                                      trailing: story.locked ? const Icon(Icons.lock_outline) : null,
                                      onTap: () => story.locked ? showProUnlockSheet(context) : context.push('/stories/${story.id}'),
                                    ),
                              ],
                            ),
                    ),
                  ),
                if (everyday.isNotEmpty) const SectionHeader('Everyday stories'),
                for (final story in everyday)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        title: Text(story.bnTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                        subtitle: Text('${story.level}, ${story.minutes} min. ${story.blurb}'),
                        trailing: story.locked
                            ? const Icon(Icons.lock_outline)
                            : learner.finishedStories.containsKey(story.id)
                            ? const Icon(Icons.check_circle, color: BoloColors.leaf)
                            : null,
                        onTap: () => story.locked ? showProUnlockSheet(context) : context.push('/stories/${story.id}'),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
