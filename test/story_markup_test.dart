import 'package:english_fluency_mobile/data/story_markup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('splits text and marked words', () {
    final segments = parseParagraph('আজ [[deadline|deadline]] ছিল, আর [[Meetings|meeting]] অনেক।');
    expect(segments.map((s) => s.text).join(), 'আজ deadline ছিল, আর Meetings অনেক।');
    final words = segments.whereType<WordSegment>().toList();
    expect(words.map((w) => w.wordId), ['deadline', 'meeting']);
    expect(words.last.text, 'Meetings');
  });

  test('plain paragraphs are one text segment', () {
    final segments = parseParagraph('কোনো শব্দ নেই।');
    expect(segments, hasLength(1));
    expect(segments.single, isA<TextSegment>());
  });

  test('word ids are unique in order of first appearance', () {
    expect(storyWordIds(['[[a|x]] [[b|y]]', '[[c|x]] [[d|z]]']), ['x', 'y', 'z']);
  });
}
