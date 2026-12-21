import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../services/speech.dart';
import '../../state/learner.dart';
import '../widgets/common.dart';

class RehearseScreen extends ConsumerWidget {
  const RehearseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(levelFilterProvider);
    final done = ref.watch(learnerProvider).callsDone;
    return Scaffold(
      appBar: AppBar(title: const Text('রিহার্সাল  Practice calls')),
      body: AsyncView(
        value: ref.watch(rehearsalsProvider),
        builder: (calls) {
          final shown = level == null ? calls : calls.where((c) => c.level == level).toList();
          return Column(
            children: [
              LevelChips(counts: levelCounts(calls.map((c) => c.level))),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final call = shown[i];
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: const CircleAvatar(child: Icon(Icons.call)),
                        title: Text('${call.partnerName}, ${call.partnerRole}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${call.level}. ${call.title} (${call.bnTitle}), about ${call.minutes} min'),
                        trailing: call.locked
                            ? const Icon(Icons.lock_outline)
                            : Text(done[call.id] == null ? 'Not tried' : 'Done ${done[call.id]}×'),
                        onTap: () => call.locked ? showProUnlockSheet(context) : context.push('/rehearse/${call.id}'),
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

/// A scripted call: the partner's lines are spoken; on your turn, a timer runs with hints you can open.
class CallScreen extends ConsumerStatefulWidget {
  const CallScreen({super.key, required this.callId});
  final String callId;

  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen> {
  int _index = -1;
  int _remaining = 0;
  bool _showHints = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    ref.read(speechProvider).stop();
    super.dispose();
  }

  Future<void> _goTo(Rehearsal call, int index) async {
    _timer?.cancel();
    if (index >= call.lines.length) {
      ref.read(learnerProvider.notifier).finishCall(call.id);
      setState(() => _index = call.lines.length);
      return;
    }
    final line = call.lines[index];
    setState(() {
      _index = index;
      _showHints = false;
      _remaining = line.seconds ?? 30;
    });
    if (line.isYou) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        if (_remaining <= 1) {
          timer.cancel();
          _goTo(call, index + 1);
        } else {
          setState(() => _remaining--);
        }
      });
    } else {
      await ref.read(speechProvider).sayAndWait(line.en);
      if (mounted && _index == index) _goTo(call, index + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BoloColors.ink,
      appBar: AppBar(backgroundColor: BoloColors.ink, foregroundColor: BoloColors.paper),
      body: AsyncView(
        value: ref.watch(rehearsalDetailProvider(widget.callId)),
        builder: (call) {
          if (call == null) return const Center(child: Text('This call isn’t available.'));
          if (call.locked) return const Center(child: ProUnlockCard());
          return DefaultTextStyle.merge(
            style: const TextStyle(color: BoloColors.paper),
            child: _body(context, call),
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, Rehearsal call) {
    final soft = BoloColors.paper.withValues(alpha: 0.7);
    if (_index < 0) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              call.title,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: BoloColors.paper),
            ),
            Text(call.bnTitle, style: TextStyle(color: soft, fontSize: 18)),
            const SizedBox(height: 16),
            Text(
              '${call.partnerName}, ${call.partnerRole}, will speak. When it’s your turn, answer out loud before the timer ends.',
              style: TextStyle(color: soft, fontSize: 16),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: BoloColors.marigold, foregroundColor: BoloColors.ink),
                onPressed: () => _goTo(call, 0),
                icon: const Icon(Icons.call),
                label: const Text('Start the call'),
              ),
            ),
          ],
        ),
      );
    }
    if (_index >= call.lines.length) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Call finished',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: BoloColors.paper),
            ),
            const SizedBox(height: 8),
            Text('Do it again tomorrow; it gets easier every time.', style: TextStyle(color: soft, fontSize: 16)),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: () => _goTo(call, 0), child: const Text('Try again')),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: BoloColors.paper),
                onPressed: () => context.pop(),
                child: const Text('Back to calls'),
              ),
            ),
          ],
        ),
      );
    }

    final line = call.lines[_index];
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${_index + 1} / ${call.lines.length}', style: TextStyle(color: soft)),
          const SizedBox(height: 16),
          Text(
            line.isYou ? 'Your turn' : call.partnerName,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: BoloColors.marigold),
          ),
          const SizedBox(height: 8),
          if (!line.isYou) ...[
            Text(line.en, style: phraseStyle(context, size: 24).copyWith(color: BoloColors.paper)),
            if ((line.bn ?? '').isNotEmpty) Text(line.bn!, style: TextStyle(color: soft, fontSize: 16)),
          ] else ...[
            Text(
              bnDigits(_remaining),
              style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w800, color: BoloColors.paper),
            ),
            const SizedBox(height: 8),
            if (_showHints)
              for (final hint in line.hints)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('• $hint', style: phraseStyle(context, size: 18).copyWith(color: BoloColors.paper)),
                )
            else
              TextButton(
                onPressed: () => setState(() => _showHints = true),
                child: const Text('Stuck? Show hints', style: TextStyle(color: BoloColors.marigold)),
              ),
          ],
          const Spacer(),
          if (line.isYou)
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: () => _goTo(call, _index + 1), child: const Text('I’m done answering')),
            ),
        ],
      ),
    );
  }
}
