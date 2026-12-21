import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/providers.dart';
import '../../state/learner.dart';
import '../widgets/common.dart';

class MissionsScreen extends ConsumerWidget {
  const MissionsScreen({super.key});

  Future<void> _pick(BuildContext context, WidgetRef ref, Mission mission) async {
    final today = DateTime.now();
    final date = await showDatePicker(
      context: context,
      helpText: mission.dateQuestion,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDate: today.add(const Duration(days: 14)),
    );
    if (date == null) return;
    ref.read(learnerProvider.notifier).setMission(mission.id, date);
    if (context.mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(learnerProvider).missionId;
    return Scaffold(
      appBar: AppBar(title: const Text('মিশন  Missions')),
      body: AsyncView(
        value: ref.watch(missionsProvider),
        builder: (missions) => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: missions.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final mission = missions[i];
            return Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                title: Text(mission.bnTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                subtitle: Text('${mission.title}\n${mission.forWhom}'),
                isThreeLine: true,
                trailing: mission.locked
                    ? const Icon(Icons.lock_outline)
                    : current == mission.id
                    ? const Icon(Icons.check_circle)
                    : Text('${mission.steps.length} steps'),
                onTap: () => mission.locked ? showProUnlockSheet(context) : _pick(context, ref, mission),
              ),
            );
          },
        ),
      ),
    );
  }
}
