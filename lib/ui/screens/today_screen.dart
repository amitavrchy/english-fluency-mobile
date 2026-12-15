import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../state/learner.dart';
import '../widgets/common.dart';

const _stepIcons = {
  'phrases': Icons.chat_bubble_outline_rounded,
  'rehearse': Icons.call_outlined,
  'fixes': Icons.edit_outlined,
  'shadow': Icons.headphones_outlined,
  'words': Icons.menu_book_outlined,
  'prompt': Icons.mic_none_rounded,
  'grammar': Icons.school_outlined,
  'story': Icons.auto_stories_outlined,
};

/// The daily plan: countdown to the mission date and today's steps.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learner = ref.watch(learnerProvider);
    final missions = ref.watch(missionsProvider);
    final streak = currentStreak(learner.activeDays, DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('আজ  Today', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(tooltip: 'More', onPressed: () => context.push('/more'), icon: const Icon(Icons.more_horiz)),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text('${bnDigits(streak)} দিন', style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
      body: AsyncView(
        value: missions,
        onRetry: () => ref.invalidate(missionsProvider),
        builder: (list) {
          final mission = list.where((m) => m.id == learner.missionId).firstOrNull;
          if (mission == null || learner.missionDate == null) return const _ChooseMission();
          return _Plan(mission: mission, date: learner.missionDate!, done: learner.doneSteps);
        },
      ),
    );
  }
}

class _ChooseMission extends StatelessWidget {
  const _ChooseMission();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Text(
        'কোন মুহূর্তের জন্য প্রস্তুতি নিচ্ছেন?',
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      Text(
        'Pick the moment you’re preparing for and its date. Your plan for each day is spread over the days you have left.',
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 16),
      ),
      const SizedBox(height: 20),
      FilledButton(onPressed: () => context.push('/missions'), child: const Text('Choose my moment')),
    ],
  );
}

class _Plan extends ConsumerWidget {
  const _Plan({required this.mission, required this.date, required this.done});

  final Mission mission;
  final DateTime date;
  final Set<String> done;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final left = daysLeft(date, DateTime.now());
    final finished = mission.steps.where((s) => done.contains(s.id)).length;
    final soft = Theme.of(context).colorScheme.onSurfaceVariant;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mission.bnTitle,
                  style: TextStyle(color: soft, fontWeight: FontWeight.w600),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(bnDigits(left), style: const TextStyle(fontSize: 72, fontWeight: FontWeight.w800, height: 1)),
                    const SizedBox(width: 8),
                    Text(left == 0 ? 'আজই' : 'দিন বাকি', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                  ],
                ),
                Container(
                  height: 8,
                  width: 110,
                  margin: const EdgeInsets.only(top: 8),
                  decoration: BoxDecoration(color: BoloColors.marigold, borderRadius: BorderRadius.circular(99)),
                ),
                const SizedBox(height: 12),
                Text('${mission.title}. $finished of ${mission.steps.length} steps done.', style: TextStyle(color: soft)),
                TextButton(onPressed: () => context.push('/missions'), child: const Text('Change mission or date')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (final step in mission.steps)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                leading: Icon(_stepIcons[step.kind] ?? Icons.circle_outlined),
                title: Text(
                  step.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    decoration: done.contains(step.id) ? TextDecoration.lineThrough : null,
                    color: done.contains(step.id) ? soft : null,
                  ),
                ),
                subtitle: Text('${step.bnTitle}, ${bnDigits(step.minutes)} মিনিট'),
                trailing: IconButton(
                  tooltip: done.contains(step.id) ? 'Mark not done' : 'Mark done',
                  onPressed: () => ref.read(learnerProvider.notifier).toggleStep(step.id),
                  icon: Icon(
                    done.contains(step.id) ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: done.contains(step.id) ? BoloColors.leaf : null,
                  ),
                ),
                onTap: () => openStep(context, step.href),
              ),
            ),
          ),
      ],
    );
  }
}

/// Maps the web app's step links to app routes.
void openStep(BuildContext context, String href) {
  final uri = Uri.parse(href);
  final path = uri.path;
  if (path.startsWith('/rehearse/')) {
    context.push(path);
  } else if (path.startsWith('/stories/')) {
    context.push(path);
  } else if (path.startsWith('/grammar/')) {
    context.push(path);
  } else if (path.startsWith('/say')) {
    context.go('/say');
  } else if (path.startsWith('/fixes')) {
    context.push('/fixes');
  } else if (path.startsWith('/vocabulary') || path.startsWith('/review')) {
    context.go('/words');
  } else if (path.startsWith('/stories')) {
    context.go('/stories');
  } else {
    context.push('/more');
  }
}
