import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/config.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/auth.dart';
import '../../data/providers.dart';
import '../../services/speech.dart';
import '../../state/learner.dart';
import '../widgets/common.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learner = ref.watch(learnerProvider);
    final items = [
      (icon: Icons.flag_outlined, title: 'Missions', bn: 'মিশন', route: '/missions'),
      (icon: Icons.school_outlined, title: 'Grammar', bn: 'গ্রামার', route: '/grammar'),
      (icon: Icons.edit_outlined, title: 'Red pen', bn: 'লাল কলম', route: '/fixes'),
      (icon: Icons.hearing_outlined, title: 'Sound pairs', bn: 'শব্দজোড়া', route: '/sounds'),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('আরও  More')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.account_circle_outlined),
                  title: Text(ref.watch(authProvider).value?.user?.name ?? 'Account'),
                  subtitle: Text(ref.watch(authProvider).value?.user?.isProActive == true ? 'Pro active' : 'Free membership'),
                ),
                ListTile(
                  title: const Text('Upgrade to Pro'),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: () => context.push('/upgrade'),
                ),
                ListTile(
                  title: Text(ref.watch(authProvider).value?.token == null ? 'Sign in' : 'Sign out'),
                  onTap: () {
                    if (ref.read(authProvider).value?.token == null) {
                      context.push('/login');
                    } else {
                      ref.read(authProvider.notifier).logout();
                    }
                  },
                ),
              ],
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 24,
                runSpacing: 12,
                children: [
                  _Stat('Streak', '${bnDigits(currentStreak(learner.activeDays, DateTime.now()))} দিন'),
                  _Stat('Words saved', bnDigits(learner.savedWords.length)),
                  _Stat('Stories read', bnDigits(learner.finishedStories.length)),
                  _Stat('Grammar lessons', bnDigits(learner.grammarScores.length)),
                  _Stat('Practice calls', bnDigits(learner.callsDone.values.fold<int>(0, (a, b) => a + b))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final item in items)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(item.icon),
                title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(item.bn),
                onTap: () => context.push(item.route),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            AppConfig.demoContent ? 'Content: built into the app (works offline).' : 'Content: ${AppConfig.apiUrl}',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
      Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
    ],
  );
}

class GrammarScreen extends ConsumerWidget {
  const GrammarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(levelFilterProvider);
    final scores = ref.watch(learnerProvider).grammarScores;
    return Scaffold(
      appBar: AppBar(title: const Text('গ্রামার  Grammar')),
      body: AsyncView(
        value: ref.watch(grammarLessonsProvider),
        builder: (lessons) {
          final shown = (level == null ? lessons : lessons.where((l) => l.level == level).toList())
            ..sort((a, b) => cefrLevels.indexOf(a.level).compareTo(cefrLevels.indexOf(b.level)));
          return Column(
            children: [
              LevelChips(counts: levelCounts(lessons.map((l) => l.level))),
              Expanded(
                child: ListView.separated(
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final lesson = shown[i];
                    return ListTile(
                      leading: LevelBadge(lesson.level),
                      title: Text(lesson.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(lesson.bnTitle),
                      trailing: lesson.locked
                          ? const Icon(Icons.lock_outline)
                          : scores[lesson.slug] == null
                          ? null
                          : Text(
                              '${scores[lesson.slug]}/${lesson.quiz.length}',
                              style: const TextStyle(color: BoloColors.leaf, fontWeight: FontWeight.w700),
                            ),
                      onTap: () => lesson.locked ? showProUnlockSheet(context) : context.push('/grammar/${lesson.slug}'),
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

class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({super.key, required this.slug});
  final String slug;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  final Map<int, String> _picked = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: AsyncView(
        value: ref.watch(grammarDetailProvider(widget.slug)),
        builder: (lesson) {
          if (lesson == null) return const Center(child: Text('This lesson isn’t ready yet.'));
          if (lesson.locked) return const Center(child: ProUnlockCard());
          return _body(context, lesson);
        },
      ),
    );
  }

  Widget _body(BuildContext context, GrammarLesson lesson) {
    final soft = Theme.of(context).colorScheme.onSurfaceVariant;
    final score = lesson.quiz.asMap().entries.where((e) => _picked[e.key] == e.value.answer).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
      children: [
        Text(lesson.level, style: TextStyle(color: soft)),
        Text(lesson.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        Text(lesson.bnTitle, style: TextStyle(color: soft, fontSize: 18)),
        const SizedBox(height: 12),
        Text(lesson.intro, style: const TextStyle(fontSize: 16)),
        const SectionHeader('The rule'),
        for (final (i, rule) in lesson.rules.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(radius: 14, child: Text('${i + 1}', style: const TextStyle(fontSize: 12))),
            title: Text(rule.en, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(rule.bn),
          ),
        const SectionHeader('Examples'),
        for (final example in lesson.examples)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(example.en, style: phraseStyle(context)),
            subtitle: Text(example.bn),
            trailing: ListenButton(example.en),
          ),
        if (lesson.mistakes.isNotEmpty) const SectionHeader('Mistakes Bangla speakers make'),
        for (final mistake in lesson.mistakes)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mistake.wrong,
                    style: phraseStyle(context)
                        .copyWith(decoration: TextDecoration.lineThrough, decorationColor: BoloColors.redpen, color: soft),
                  ),
                  Text(mistake.right, style: phraseStyle(context).copyWith(fontWeight: FontWeight.w700)),
                  Text(mistake.bnWhy, style: TextStyle(color: soft, fontSize: 13)),
                ],
              ),
            ),
          ),
        const SectionHeader('Check yourself'),
        for (final (i, question) in lesson.quiz.indexed) ...[
          Text('${i + 1}. ${question.prompt}', style: phraseStyle(context)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in question.options)
                ChoiceChip(
                  label: Text(option),
                  selected: _picked[i] == option,
                  selectedColor: option == question.answer ? BoloColors.leafWash : BoloColors.redpenWash,
                  onSelected: _picked.containsKey(i)
                      ? null
                      : (_) {
                          setState(() => _picked[i] = option);
                          if (_picked.length == lesson.quiz.length) {
                            final final_ = lesson.quiz.asMap().entries.where((e) => _picked[e.key] == e.value.answer).length;
                            ref.read(learnerProvider.notifier).finishGrammar(lesson.slug, final_);
                          }
                        },
                ),
            ],
          ),
          if (_picked.containsKey(i) && _picked[i] != question.answer)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Answer: ${question.answer}',
                style: const TextStyle(color: BoloColors.leaf, fontWeight: FontWeight.w700),
              ),
            ),
          const SizedBox(height: 14),
        ],
        if (_picked.length == lesson.quiz.length && lesson.quiz.isNotEmpty)
          Text(
            '${bnDigits(score)}/${bnDigits(lesson.quiz.length)} সঠিক',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
      ],
    );
  }
}

class FixesScreen extends ConsumerWidget {
  const FixesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(levelFilterProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('লাল কলম  Red pen')),
      body: AsyncView(
        value: ref.watch(fixesProvider),
        builder: (fixes) {
          final shown = level == null ? fixes : fixes.where((f) => f.level == level).toList();
          final soft = Theme.of(context).colorScheme.onSurfaceVariant;
          return Column(
            children: [
              LevelChips(counts: levelCounts(fixes.map((f) => f.level))),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final fix = shown[i];
                    if (fix.locked) {
                      return Card(
                        child: ListTile(
                          title: Text(fix.wrong),
                          trailing: const Icon(Icons.lock_outline),
                          onTap: () => showProUnlockSheet(context),
                        ),
                      );
                    }
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fix.wrong,
                              style: phraseStyle(context).copyWith(
                                decoration: TextDecoration.lineThrough,
                                decorationColor: BoloColors.redpen,
                                decorationThickness: 2.5,
                                color: soft,
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(fix.right, style: phraseStyle(context, size: 19).copyWith(fontWeight: FontWeight.w700)),
                                ),
                                ListenButton(fix.right),
                              ],
                            ),
                            Text(fix.bnWhy, style: TextStyle(color: soft)),
                          ],
                        ),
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

/// Sound pairs: hear one word of a pair and pick which it was.
class SoundsScreen extends ConsumerStatefulWidget {
  const SoundsScreen({super.key});

  @override
  ConsumerState<SoundsScreen> createState() => _SoundsScreenState();
}

class _SoundsScreenState extends ConsumerState<SoundsScreen> {
  int _round = 0;
  String? _picked;
  int _right = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('শব্দজোড়া  Sound pairs')),
      body: AsyncView(
        value: ref.watch(soundPairsProvider),
        builder: (pairs) {
          if (pairs.isEmpty) return const SizedBox();
          final pair = pairs[_round % pairs.length];
          if (pair.locked) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ProUnlockCard(),
                  TextButton(onPressed: () => setState(() => _round++), child: const Text('Next')),
                ],
              ),
            );
          }
          final target = (_round * 7 % 3 == 0) ? pair.a : pair.b;
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${pair.contrast}. Score ${bnDigits(_right)}/${bnDigits(_round)}',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => ref.read(speechProvider).say(target),
                  icon: const Icon(Icons.volume_up),
                  label: const Text('Play the word'),
                ),
                const SizedBox(height: 24),
                for (final option in [pair.a, pair.b])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(64),
                        backgroundColor: _picked == null
                            ? null
                            : (option == target ? BoloColors.leafWash : (option == _picked ? BoloColors.redpenWash : null)),
                      ),
                      onPressed: _picked != null
                          ? null
                          : () => setState(() {
                              _picked = option;
                              if (option == target) _right++;
                            }),
                      child: Text(option, style: phraseStyle(context, size: 24)),
                    ),
                  ),
                if (_picked != null) ...[
                  Text(pair.bnTip, style: const TextStyle(fontSize: 15)),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => setState(() {
                      _round++;
                      _picked = null;
                    }),
                    child: const Text('Next'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
