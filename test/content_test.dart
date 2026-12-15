import 'package:english_fluency_mobile/data/content_repository.dart';
import 'package:english_fluency_mobile/data/models.dart';
import 'package:english_fluency_mobile/data/story_markup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final repo = AssetContentRepository();

  test('bundled content loads and has every level', () async {
    final words = await repo.words();
    final stories = await repo.stories();
    final phrases = await repo.phrases();
    expect(words.length, greaterThan(4000));
    expect(stories.length, greaterThan(400));
    expect(phrases.length, greaterThan(300));
    expect((await repo.missions()), isNotEmpty);
    expect((await repo.rehearsals()), isNotEmpty);
    expect((await repo.fixes()), isNotEmpty);
    expect((await repo.grammarLessons()), isNotEmpty);
    expect((await repo.soundPairs()), isNotEmpty);
    expect(words.map((w) => w.level).toSet(), containsAll(cefrLevels));
  });

  test('every story word points at a real word', () async {
    final ids = {for (final w in await repo.words()) w.id};
    final missing = <String>[];
    for (final story in await repo.stories()) {
      missing.addAll(storyWordIds(story.paragraphs).where((id) => !ids.contains(id)).map((id) => '${story.id}:$id'));
    }
    expect(missing, isEmpty);
  });

  test('series list their chapters in order', () async {
    final stories = {for (final s in await repo.stories()) s.id: s};
    for (final series in await repo.storySeries()) {
      for (final (i, id) in series.storyIds.indexed) {
        expect(stories[id]?.series?.chapter, i + 1, reason: id);
      }
    }
  });

  test('phrase search matches Bangla and Banglish', () async {
    final phrases = await repo.phrases();
    final p = phrases.first;
    expect(p.matches(''), isTrue);
    expect(p.matches(p.bn.substring(0, 2)), isTrue);
    if (p.roman.isNotEmpty) expect(p.matches(p.roman.first), isTrue);
    expect(p.matches('zzzz-no-such-thing'), isFalse);
  });
}
