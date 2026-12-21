import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../data/story_markup.dart';
import '../../state/learner.dart';
import '../widgets/common.dart';

class StoryReaderScreen extends ConsumerStatefulWidget {
  const StoryReaderScreen({super.key, required this.storyId});
  final String storyId;

  @override
  ConsumerState<StoryReaderScreen> createState() => _StoryReaderScreenState();
}

class _StoryReaderScreenState extends ConsumerState<StoryReaderScreen> {
  final Set<String> _opened = {};
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stories = ref.watch(storyDetailProvider(widget.storyId));
    final words = ref.watch(wordIndexProvider);
    return Scaffold(
      appBar: AppBar(),
      body: AsyncView(
        value: stories,
        builder: (story) {
          if (story == null) return const Center(child: Text('This story isn’t available.'));
          if (story.locked) return const Center(child: ProUnlockCard());
          return AsyncView(
            value: words,
            builder: (index) => _body(context, story, {...index, for (final word in story.storyWords) word.id: word}),
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, Story story, Map<String, Word> index) {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
    final ids = storyWordIds(story.paragraphs).where(index.containsKey).toList();
    final soft = Theme.of(context).colorScheme.onSurfaceVariant;
    final series = story.series;
    final next = series == null || series.chapter >= 10 ? null : '${series.id}-${series.chapter + 1}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
      children: [
        Text(
          [if (series != null) '${series.bnTitle}, chapter ${series.chapter}', '${story.level}, ${story.minutes} min'].join('. '),
          style: TextStyle(color: soft),
        ),
        const SizedBox(height: 6),
        Text(story.bnTitle, style: phraseStyle(context, size: 30).copyWith(fontWeight: FontWeight.w700)),
        Text(story.title, style: TextStyle(color: soft)),
        const SizedBox(height: 12),
        Text('${_opened.length} of ${ids.length} words opened. Tap an underlined word.', style: TextStyle(color: soft, fontSize: 13)),
        const SizedBox(height: 16),
        for (final paragraph in story.paragraphs)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Text.rich(
              TextSpan(
                style: phraseStyle(context, size: 19).copyWith(height: 1.9),
                children: [
                  for (final segment in parseParagraph(paragraph))
                    if (segment is WordSegment && index[segment.wordId] != null)
                      TextSpan(
                        text: segment.text,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                          decorationColor: BoloColors.marigold,
                          decorationThickness: 2.5,
                          backgroundColor: _opened.contains(segment.wordId) ? BoloColors.marigoldWash : null,
                          color: _opened.contains(segment.wordId) ? BoloColors.ink : null,
                        ),
                        recognizer: _tap(() {
                          setState(() => _opened.add(segment.wordId));
                          showWordSheet(context, ref, index[segment.wordId]!);
                        }),
                      )
                    else
                      TextSpan(text: segment.text),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        FilledButton(onPressed: () => _quiz(context, story, ids.map((id) => index[id]!).toList()), child: const Text('Check yourself')),
        if (next != null) ...[
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => context.pushReplacement('/stories/$next'), child: const Text('Next chapter')),
        ],
      ],
    );
  }

  TapGestureRecognizer _tap(VoidCallback onTap) {
    final recognizer = TapGestureRecognizer()..onTap = onTap;
    _recognizers.add(recognizer);
    return recognizer;
  }

  /// A short meaning check built from the story's own words.
  Future<void> _quiz(BuildContext context, Story story, List<Word> words) async {
    if (words.isEmpty) return;
    final questions = words.where((w) => w.bnMeaning.isNotEmpty).take(8).toList();
    if (questions.isEmpty) return;
    var score = 0;
    for (var i = 0; i < questions.length; i++) {
      final word = questions[i];
      final others = [...words]..remove(word);
      others.shuffle();
      final options = [word.bnMeaning, ...others.take(3).map((w) => w.bnMeaning)]..shuffle();
      if (!context.mounted) return;
      final picked = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text('${i + 1}/${questions.length}: ${word.lemma}', style: phraseStyle(context, size: 24)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final option in options)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(onPressed: () => Navigator.pop(context, option), child: Text(option)),
                  ),
                ),
            ],
          ),
        ),
      );
      if (picked == word.bnMeaning) score++;
    }
    ref.read(learnerProvider.notifier).finishStory(story.id, score, words.map((w) => w.id));
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${bnDigits(score)}/${bnDigits(questions.length)} সঠিক'),
        content: const Text('The story’s words are saved to your words.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
      ),
    );
  }
}
