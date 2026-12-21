import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../widgets/common.dart';

/// Say it: type what you want to say in Bangla, Banglish or English; get the English in three registers.
class SayScreen extends ConsumerStatefulWidget {
  const SayScreen({super.key});

  @override
  ConsumerState<SayScreen> createState() => _SayScreenState();
}

class _SayScreenState extends ConsumerState<SayScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final level = ref.watch(levelFilterProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('বলতে চাই  Say it')),
      body: AsyncView(
        value: ref.watch(phrasesProvider),
        builder: (phrases) {
          final matching = phrases.where((p) => p.matches(_query)).toList();
          final shown = level == null ? matching : matching.where((p) => p.level == level).toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'বাংলায় লিখুন, বা “deri hobe”'),
                ),
              ),
              LevelChips(counts: levelCounts(matching.map((p) => p.level))),
              const SizedBox(height: 8),
              Expanded(
                child: shown.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No phrase matches yet. Try a shorter word, or Banglish like “somoy”.'),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: shown.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => PhraseCard(phrase: shown[i]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class PhraseCard extends StatefulWidget {
  const PhraseCard({super.key, required this.phrase});
  final Phrase phrase;

  @override
  State<PhraseCard> createState() => _PhraseCardState();
}

class _PhraseCardState extends State<PhraseCard> {
  late String _register = widget.phrase.variants.any((v) => v.register == 'polite')
      ? 'polite'
      : (widget.phrase.variants.firstOrNull?.register ?? '');

  @override
  Widget build(BuildContext context) {
    final phrase = widget.phrase;
    if (phrase.locked) {
      return Card(
        child: ListTile(title: Text(phrase.bn), trailing: const Icon(Icons.lock_outline), onTap: () => showProUnlockSheet(context)),
      );
    }
    if (phrase.variants.isEmpty) return Card(child: ListTile(title: Text(phrase.bn)));
    final variant = phrase.variants.firstWhere((v) => v.register == _register, orElse: () => phrase.variants.first);
    final soft = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${phrase.level}, ${phrase.situation}', style: TextStyle(color: soft, fontSize: 13)),
                ),
              ],
            ),
            Text(phrase.bn, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                for (final v in phrase.variants)
                  ButtonSegment(
                    value: v.register,
                    label: Text(v.register.isEmpty ? 'Other' : v.register[0].toUpperCase() + v.register.substring(1)),
                  ),
              ],
              selected: {_register},
              onSelectionChanged: (selection) => setState(() => _register = selection.first),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(variant.en, style: phraseStyle(context, size: 19))),
                ListenButton(variant.en),
              ],
            ),
            if ((variant.note ?? '').isNotEmpty) Text(variant.note!, style: TextStyle(color: soft, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
