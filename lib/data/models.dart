// Content models, in the same JSON shape the web app and the backend `/life` API use.

typedef Json = Map<String, dynamic>;

const cefrLevels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

String _s(Object? value) => value is String ? value : '';
List<String> _strings(Object? value) => value is List ? value.whereType<String>().toList() : const [];
List<Json> _maps(Object? value) => value is List
    ? value
          .whereType<Map>()
          .map(
            (m) => Map<String, dynamic>.fromEntries(m.entries.where((e) => e.key is String).map((e) => MapEntry(e.key as String, e.value))),
          )
          .toList()
    : const [];

class Word {
  Word({
    required this.id,
    required this.lemma,
    required this.partOfSpeech,
    required this.level,
    required this.bnMeaning,
    this.enDefinition = '',
    this.ipa,
    this.example,
    this.exampleBn,
    this.contextBn,
    this.contextStoryId,
    this.locked = false,
  });

  factory Word.fromJson(Json json) {
    final meanings = _maps(json['meanings']);
    final examples = _maps(json['examples']);
    final context = json['context'] is Map
        ? Map<String, dynamic>.fromEntries(
            (json['context'] as Map).entries.where((e) => e.key is String).map((e) => MapEntry(e.key as String, e.value)),
          )
        : null;
    return Word(
      locked: json['locked'] == true,
      id: _s(json['id']),
      lemma: _s(json['lemma']),
      partOfSpeech: _s(json['partOfSpeech']),
      level: _s(json['level']),
      bnMeaning: meanings.isEmpty ? '' : _s(meanings.first['bnMeaning']),
      enDefinition: meanings.isEmpty ? '' : _s(meanings.first['enDefinition']),
      ipa: json['ipa'] is String ? json['ipa'] as String : null,
      example: examples.isEmpty ? null : _s(examples.first['en']),
      exampleBn: examples.isEmpty ? null : _s(examples.first['bn']),
      contextBn: context == null ? null : _s(context['bn']),
      contextStoryId: context == null ? null : _s(context['storyId']),
    );
  }

  final bool locked;
  final String id;
  final String lemma;
  final String partOfSpeech;
  final String level;
  final String bnMeaning;
  final String enDefinition;
  final String? ipa;
  final String? example;
  final String? exampleBn;
  final String? contextBn;
  final String? contextStoryId;
}

class StorySeriesRef {
  StorySeriesRef({required this.id, required this.title, required this.bnTitle, required this.chapter});
  final String id;
  final String title;
  final String bnTitle;
  final int chapter;
}

class Story {
  Story({
    required this.id,
    required this.title,
    required this.bnTitle,
    required this.blurb,
    required this.level,
    required this.minutes,
    required this.paragraphs,
    this.missionId,
    this.series,
    this.storyWords = const [],
    this.locked = false,
  });

  factory Story.fromJson(Json json) {
    final series = json['series'] is Map
        ? Map<String, dynamic>.fromEntries(
            (json['series'] as Map).entries.where((e) => e.key is String).map((e) => MapEntry(e.key as String, e.value)),
          )
        : null;
    return Story(
      locked: json['locked'] == true,
      id: _s(json['id']),
      title: _s(json['title']),
      bnTitle: _s(json['bnTitle']),
      blurb: _s(json['blurb']),
      level: _s(json['level']),
      minutes: (json['minutes'] is num ? (json['minutes'] as num).toInt() : null) ?? 5,
      paragraphs: _strings(json['paragraphs']),
      storyWords: _maps(json['storyWords']).map(Word.fromJson).toList(),
      missionId: json['missionId'] is String ? json['missionId'] as String : null,
      series: series == null
          ? null
          : StorySeriesRef(
              id: _s(series['id']),
              title: _s(series['title']),
              bnTitle: _s(series['bnTitle']),
              chapter: (series['chapter'] is num ? (series['chapter'] as num).toInt() : null) ?? 1,
            ),
    );
  }

  final bool locked;
  final String id;
  final String title;
  final String bnTitle;
  final String blurb;
  final String level;
  final int minutes;
  final List<String> paragraphs;
  final List<Word> storyWords;
  final String? missionId;
  final StorySeriesRef? series;
}

class StorySeries {
  StorySeries({
    required this.id,
    required this.title,
    required this.bnTitle,
    required this.blurb,
    required this.level,
    required this.theme,
    required this.storyIds,
    required this.wordCount,
    this.locked = false,
  });

  factory StorySeries.fromJson(Json json) => StorySeries(
    locked: json['locked'] == true,
    id: _s(json['id']),
    title: _s(json['title']),
    bnTitle: _s(json['bnTitle']),
    blurb: _s(json['blurb']),
    level: _s(json['level']),
    theme: _s(json['theme']),
    storyIds: _strings(json['storyIds']),
    wordCount: (json['wordCount'] is num ? (json['wordCount'] as num).toInt() : null) ?? 0,
  );

  final bool locked;
  final String id;
  final String title;
  final String bnTitle;
  final String blurb;
  final String level;
  final String theme;
  final List<String> storyIds;
  final int wordCount;
}

class MissionStep {
  MissionStep({
    required this.id,
    required this.kind,
    required this.title,
    required this.bnTitle,
    required this.minutes,
    required this.href,
  });

  factory MissionStep.fromJson(Json json) => MissionStep(
    id: _s(json['id']),
    kind: _s(json['kind']),
    title: _s(json['title']),
    bnTitle: _s(json['bnTitle']),
    minutes: (json['minutes'] is num ? (json['minutes'] as num).toInt() : null) ?? 3,
    href: _s(json['href']),
  );

  final String id;
  final String kind;
  final String title;
  final String bnTitle;
  final int minutes;
  final String href;
}

class Mission {
  Mission({
    required this.id,
    required this.title,
    required this.bnTitle,
    required this.forWhom,
    required this.dateQuestion,
    required this.steps,
    required this.wordIds,
    this.locked = false,
  });

  factory Mission.fromJson(Json json) => Mission(
    locked: json['locked'] == true,
    id: _s(json['id']),
    title: _s(json['title']),
    bnTitle: _s(json['bnTitle']),
    forWhom: _s(json['forWhom']),
    dateQuestion: _s(json['dateQuestion']),
    steps: _maps(json['steps']).map(MissionStep.fromJson).toList(),
    wordIds: _strings(json['wordIds']),
  );

  final bool locked;
  final String id;
  final String title;
  final String bnTitle;
  final String forWhom;
  final String dateQuestion;
  final List<MissionStep> steps;
  final List<String> wordIds;
}

class PhraseVariant {
  PhraseVariant({required this.en, required this.register, this.note});
  final String en;
  final String register;
  final String? note;
}

class Phrase {
  Phrase({
    required this.id,
    required this.bn,
    required this.roman,
    required this.situation,
    required this.missionIds,
    required this.variants,
    required this.level,
    this.locked = false,
  });

  factory Phrase.fromJson(Json json) => Phrase(
    locked: json['locked'] == true,
    id: _s(json['id']),
    bn: _s(json['bn']),
    roman: _strings(json['roman']),
    situation: _s(json['situation']),
    missionIds: _strings(json['missionIds']),
    variants: _maps(json['variants'])
        .map((v) => PhraseVariant(en: _s(v['en']), register: _s(v['register']), note: v['note'] is String ? v['note'] as String : null))
        .toList(),
    level: _s(json['level']).isEmpty ? 'B1' : _s(json['level']),
  );

  final bool locked;
  final String id;
  final String bn;
  final List<String> roman;
  final String situation;
  final List<String> missionIds;
  final List<PhraseVariant> variants;
  final String level;

  /// Search across Bangla, Banglish keywords, the situation and the English versions.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final haystack = [bn, situation, ...roman, ...variants.map((v) => v.en)].join(' ').toLowerCase();
    return q.split(RegExp(r'\s+')).every(haystack.contains);
  }
}

class RehearsalLine {
  RehearsalLine({required this.speaker, required this.en, this.bn, this.hints = const [], this.seconds});
  final String speaker;
  final String en;
  final String? bn;
  final List<String> hints;
  final int? seconds;
  bool get isYou => speaker == 'you';
}

class Rehearsal {
  Rehearsal({
    required this.id,
    required this.missionId,
    required this.title,
    required this.bnTitle,
    required this.partnerName,
    required this.partnerRole,
    required this.minutes,
    required this.lines,
    required this.level,
    this.locked = false,
  });

  factory Rehearsal.fromJson(Json json) {
    final partner = json['partner'] is Map
        ? Map<String, dynamic>.fromEntries(
            (json['partner'] as Map).entries.where((e) => e.key is String).map((e) => MapEntry(e.key as String, e.value)),
          )
        : const <String, dynamic>{};
    return Rehearsal(
      locked: json['locked'] == true,
      id: _s(json['id']),
      missionId: _s(json['missionId']),
      title: _s(json['title']),
      bnTitle: _s(json['bnTitle']),
      partnerName: _s(partner['name']),
      partnerRole: _s(partner['role']),
      minutes: (json['minutes'] is num ? (json['minutes'] as num).toInt() : null) ?? 5,
      lines: _maps(json['lines'])
          .map(
            (l) => RehearsalLine(
              speaker: _s(l['speaker']),
              en: _s(l['en']),
              bn: l['bn'] is String ? l['bn'] as String : null,
              hints: _strings(l['hints']),
              seconds: (l['seconds'] is num ? (l['seconds'] as num).toInt() : null),
            ),
          )
          .toList(),
      level: _s(json['level']).isEmpty ? 'B1' : _s(json['level']),
    );
  }

  final bool locked;
  final String id;
  final String missionId;
  final String title;
  final String bnTitle;
  final String partnerName;
  final String partnerRole;
  final int minutes;
  final List<RehearsalLine> lines;
  final String level;
}

class Fix {
  Fix({
    required this.id,
    required this.wrong,
    required this.right,
    required this.bnWhy,
    required this.category,
    required this.level,
    this.locked = false,
  });

  factory Fix.fromJson(Json json) => Fix(
    locked: json['locked'] == true,
    id: _s(json['id']),
    wrong: _s(json['wrong']),
    right: _s(json['right']),
    bnWhy: _s(json['bnWhy']),
    category: _s(json['category']),
    level: _s(json['level']).isEmpty ? 'B1' : _s(json['level']),
  );

  final bool locked;
  final String id;
  final String wrong;
  final String right;
  final String bnWhy;
  final String category;
  final String level;
}

class QuizQuestion {
  QuizQuestion({required this.prompt, required this.options, required this.answer});
  final String prompt;
  final List<String> options;
  final String answer;
}

class GrammarLesson {
  GrammarLesson({
    required this.slug,
    required this.title,
    required this.bnTitle,
    required this.level,
    required this.intro,
    required this.rules,
    required this.examples,
    required this.mistakes,
    required this.quiz,
    this.locked = false,
  });

  factory GrammarLesson.fromJson(Json json) => GrammarLesson(
    locked: json['locked'] == true,
    slug: _s(json['slug']),
    title: _s(json['title']),
    bnTitle: _s(json['bnTitle']),
    level: _s(json['level']),
    intro: _s(json['intro']),
    rules: _maps(json['rules']).map((r) => (en: _s(r['en']), bn: _s(r['bn']))).toList(),
    examples: _maps(json['examples']).map((e) => (en: _s(e['en']), bn: _s(e['bn']))).toList(),
    mistakes: _maps(json['mistakes']).map((m) => (wrong: _s(m['wrong']), right: _s(m['right']), bnWhy: _s(m['bnWhy']))).toList(),
    quiz: _maps(json['quiz'])
        .map((q) => QuizQuestion(prompt: _s(q['prompt']), options: _strings(q['options']), answer: _s(q['answer'])))
        .toList(),
  );

  final bool locked;
  final String slug;
  final String title;
  final String bnTitle;
  final String level;
  final String intro;
  final List<({String en, String bn})> rules;
  final List<({String en, String bn})> examples;
  final List<({String wrong, String right, String bnWhy})> mistakes;
  final List<QuizQuestion> quiz;
}

class SoundPair {
  SoundPair({
    required this.id,
    required this.contrast,
    required this.a,
    required this.b,
    required this.bnTip,
    required this.level,
    this.locked = false,
  });

  factory SoundPair.fromJson(Json json) => SoundPair(
    locked: json['locked'] == true,
    id: _s(json['id']),
    contrast: _s(json['contrast']),
    a: _s(json['a']),
    b: _s(json['b']),
    bnTip: _s(json['bnTip']),
    level: _s(json['level']).isEmpty ? 'A2' : _s(json['level']),
  );

  final bool locked;
  final String id;
  final String contrast;
  final String a;
  final String b;
  final String bnTip;
  final String level;
}
