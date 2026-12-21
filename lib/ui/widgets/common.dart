import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/api.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../services/speech.dart';

/// Loading and error states for any async content.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.builder, this.onRetry});

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: builder,
      loading: () => const Center(
        child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()),
      ),
      error: (error, _) => error is ProRequiredException
          ? const Center(child: ProUnlockCard())
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Couldn’t load this.', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '$error',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    if (onRetry != null) ...[
                      const SizedBox(height: 12),
                      OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

/// A1–C2 chips bound to the shared level filter. `counts` shows how many items each level has.
class LevelChips extends ConsumerWidget {
  const LevelChips({super.key, this.counts});

  final Map<String, int>? counts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(levelFilterProvider);
    final options = <String?>[null, ...cefrLevels];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final option = options[i];
          final count = option == null ? null : counts?[option];
          return ChoiceChip(
            label: Text(option == null ? 'All levels' : (count == null ? option : '$option  $count')),
            selected: level == option,
            onSelected: (_) => ref.read(levelFilterProvider.notifier).set(option),
          );
        },
      ),
    );
  }
}

Map<String, int> levelCounts(Iterable<String> levels) {
  final counts = <String, int>{};
  for (final level in levels) {
    counts[level] = (counts[level] ?? 0) + 1;
  }
  return counts;
}

class LevelBadge extends StatelessWidget {
  const LevelBadge(this.level, {super.key});
  final String level;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: Theme.of(context).colorScheme.outlineVariant, borderRadius: BorderRadius.circular(999)),
    child: Text(level, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
  );
}

class ListenButton extends ConsumerWidget {
  const ListenButton(this.text, {super.key, this.tooltip = 'Listen'});
  final String text;
  final String tooltip;

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton.filledTonal(
    tooltip: tooltip,
    onPressed: () => ref.read(speechProvider).say(text),
    icon: const Icon(Icons.volume_up_rounded),
  );
}

/// Bottom sheet with a word's meaning, example and listen button.
Future<void> showWordSheet(BuildContext context, WidgetRef ref, Word word) {
  if (word.locked) return showProUnlockSheet(context);
  ref.read(speechProvider).say(word.lemma);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final soft = Theme.of(context).colorScheme.onSurfaceVariant;
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(word.lemma, style: phraseStyle(context, size: 30))),
                ListenButton(word.lemma),
              ],
            ),
            Text('${word.partOfSpeech.toLowerCase()}, ${word.level}', style: TextStyle(color: soft)),
            const SizedBox(height: 12),
            Text(word.bnMeaning, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            if (word.enDefinition.isNotEmpty) Text(word.enDefinition, style: TextStyle(color: soft)),
            if (word.example != null) ...[
              const SizedBox(height: 12),
              Text(word.example!, style: phraseStyle(context)),
              if ((word.exampleBn ?? '').isNotEmpty) Text(word.exampleBn!, style: TextStyle(color: soft)),
            ],
          ],
        ),
      );
    },
  );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        if (subtitle != null) Text(subtitle!, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    ),
  );
}

class ProUnlockCard extends StatelessWidget {
  const ProUnlockCard({super.key});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_outline),
          const Text('Unlock all lessons with Bolo Pro'),
          const Text('৳100 / month via bKash'),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => context.push('/upgrade'), child: const Text('Upgrade to Pro')),
        ],
      ),
    ),
  );
}

Future<void> showProUnlockSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  builder: (context) => const Padding(padding: EdgeInsets.all(16), child: ProUnlockCard()),
);
