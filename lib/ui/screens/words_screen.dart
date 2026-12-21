import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/providers.dart';
import '../../state/learner.dart';
import '../widgets/common.dart';

const _levelOrder = {'C1': 0, 'C2': 1, 'B2': 2, 'B1': 3, 'A2': 4, 'A1': 5};

/// All words, advanced first, with search, level filter and saving.
class WordsScreen extends ConsumerStatefulWidget {
  const WordsScreen({super.key});

  @override
  ConsumerState<WordsScreen> createState() => _WordsScreenState();
}

class _WordsScreenState extends ConsumerState<WordsScreen> {
  String _query = '';
  bool _savedOnly = false;

  @override
  Widget build(BuildContext context) {
    final level = ref.watch(levelFilterProvider);
    final saved = ref.watch(learnerProvider).savedWords;
    return Scaffold(
      appBar: AppBar(title: const Text('শব্দ  Words')),
      body: AsyncView(
        value: ref.watch(wordsProvider),
        builder: (words) {
          final q = _query.trim().toLowerCase();
          final matching =
              words
                  .where((w) => q.isEmpty || w.lemma.toLowerCase().startsWith(q) || w.bnMeaning.contains(q))
                  .where((w) => !_savedOnly || saved.contains(w.id))
                  .toList()
                ..sort((a, b) => (_levelOrder[a.level] ?? 9).compareTo(_levelOrder[b.level] ?? 9));
          final shown = level == null ? matching : matching.where((w) => w.level == level).toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search in English or Bangla'),
                ),
              ),
              LevelChips(counts: levelCounts(matching.map((w) => w.level))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text(
                      '${shown.length} words, ${bnDigits(saved.length)} saved',
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    const Spacer(),
                    FilterChip(
                      label: const Text('Saved only'),
                      selected: _savedOnly,
                      onSelected: (value) => setState(() => _savedOnly = value),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, indent: 16, endIndent: 16),
                  itemBuilder: (context, i) {
                    final word = shown[i];
                    final isSaved = saved.contains(word.id);
                    return ListTile(
                      title: Text(word.lemma, style: phraseStyle(context, size: 19).copyWith(fontWeight: FontWeight.w700)),
                      subtitle: Text('${word.level}, ${word.bnMeaning}'),
                      onTap: () => showWordSheet(context, ref, word),
                      trailing: word.locked
                          ? const Icon(Icons.lock_outline)
                          : IconButton(
                              tooltip: isSaved ? 'Remove from saved' : 'Save',
                              onPressed: () => ref.read(learnerProvider.notifier).toggleWord(word.id),
                              icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border),
                            ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
