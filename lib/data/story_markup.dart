/// Story text marks English target words as `[[shown form|wordId]]`, the same markup the web app uses.
sealed class StorySegment {
  const StorySegment(this.text);
  final String text;
}

class TextSegment extends StorySegment {
  const TextSegment(super.text);
}

class WordSegment extends StorySegment {
  const WordSegment(super.text, this.wordId);
  final String wordId;
}

final _mark = RegExp(r'\[\[([^|\]]+)\|([^\]]+)\]\]');

List<StorySegment> parseParagraph(String paragraph) {
  final segments = <StorySegment>[];
  var last = 0;
  for (final match in _mark.allMatches(paragraph)) {
    if (match.start > last) segments.add(TextSegment(paragraph.substring(last, match.start)));
    segments.add(WordSegment(match.group(1)!, match.group(2)!));
    last = match.end;
  }
  if (last < paragraph.length) segments.add(TextSegment(paragraph.substring(last)));
  return segments;
}

/// Target word ids in order of first appearance.
List<String> storyWordIds(List<String> paragraphs) {
  final ids = <String>[];
  for (final paragraph in paragraphs) {
    for (final segment in parseParagraph(paragraph)) {
      if (segment is WordSegment && !ids.contains(segment.wordId)) ids.add(segment.wordId);
    }
  }
  return ids;
}
