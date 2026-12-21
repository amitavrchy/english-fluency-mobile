import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../app/config.dart';
import 'models.dart';
import 'api.dart';
export 'api.dart' show ApiException, ProRequiredException;

/// Where learning content comes from: the bundled assets or the backend's `/life` API.
abstract class ContentRepository {
  Future<List<Mission>> missions();
  Future<List<Phrase>> phrases();
  Future<List<Rehearsal>> rehearsals();
  Future<List<Fix>> fixes();
  Future<List<Story>> stories();
  Future<List<StorySeries>> storySeries();
  Future<List<Word>> words();
  Future<List<GrammarLesson>> grammarLessons();
  Future<List<SoundPair>> soundPairs();
  Future<Story?> storyById(String id);
  Future<Rehearsal?> rehearsalById(String id);
  Future<GrammarLesson?> grammarLessonBySlug(String slug);

  factory ContentRepository.fromConfig() => AppConfig.demoContent ? AssetContentRepository() : ApiContentRepository(AppConfig.apiUrl);
}

/// Decodes big JSON off the UI thread.
Future<List<Json>> _decodeList(String raw) => compute(_decode, raw);

List<Json> _decode(String raw) => (jsonDecode(raw) as List).whereType<Map>().map((m) => m.cast<String, dynamic>()).toList();

class AssetContentRepository implements ContentRepository {
  AssetContentRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  Future<List<Json>> _read(String name) async => _decodeList(await _bundle.loadString('assets/content/$name.json'));

  @override
  Future<List<Mission>> missions() async => (await _read('missions')).map(Mission.fromJson).toList();
  @override
  Future<List<Phrase>> phrases() async => (await _read('phrases')).map(Phrase.fromJson).toList();
  @override
  Future<List<Rehearsal>> rehearsals() async => (await _read('rehearsals')).map(Rehearsal.fromJson).toList();
  @override
  Future<List<Fix>> fixes() async => (await _read('fixes')).map(Fix.fromJson).toList();
  @override
  Future<List<Story>> stories() async => (await _read('stories')).map(Story.fromJson).toList();
  @override
  Future<List<StorySeries>> storySeries() async => (await _read('story-series')).map(StorySeries.fromJson).toList();
  @override
  Future<List<Word>> words() async => (await _read('words')).map(Word.fromJson).toList();
  @override
  Future<List<GrammarLesson>> grammarLessons() async => (await _read('grammar-lessons')).map(GrammarLesson.fromJson).toList();
  @override
  Future<List<SoundPair>> soundPairs() async => (await _read('sound-pairs')).map(SoundPair.fromJson).toList();
  @override
  Future<Story?> storyById(String id) async => (await stories()).where((s) => s.id == id).firstOrNull;
  @override
  Future<Rehearsal?> rehearsalById(String id) async => (await rehearsals()).where((s) => s.id == id).firstOrNull;
  @override
  Future<GrammarLesson?> grammarLessonBySlug(String slug) async => (await grammarLessons()).where((s) => s.slug == slug).firstOrNull;
}

class ApiContentRepository implements ContentRepository {
  ApiContentRepository(this.baseUrl, {http.Client? client, String? token}) : _api = ApiClient(baseUrl, client: client, token: token);
  final String baseUrl;
  final ApiClient _api;
  Future<List<Json>> _get(String path) async {
    final data = await _api.request(path);
    if (data is! List) throw ApiException('Unexpected response from the server.');
    return data.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
  }

  Future<T?> _detail<T>(String path, T Function(Json) parse) async {
    try {
      final data = await _api.request(path);
      if (data is! Map) throw ApiException('Unexpected response from the server.');
      return parse(Map<String, dynamic>.from(data));
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<Story?> storyById(String id) => _detail('life/stories/${Uri.encodeComponent(id)}', Story.fromJson);
  @override
  Future<Rehearsal?> rehearsalById(String id) => _detail('life/rehearsals/${Uri.encodeComponent(id)}', Rehearsal.fromJson);
  @override
  Future<GrammarLesson?> grammarLessonBySlug(String slug) =>
      _detail('life/grammar-lessons/${Uri.encodeComponent(slug)}', GrammarLesson.fromJson);
  @override
  Future<List<Mission>> missions() async => (await _get('life/missions')).map(Mission.fromJson).toList();
  @override
  Future<List<Phrase>> phrases() async => (await _get('life/phrases')).map(Phrase.fromJson).toList();
  @override
  Future<List<Rehearsal>> rehearsals() async => (await _get('life/rehearsals')).map(Rehearsal.fromJson).toList();
  @override
  Future<List<Fix>> fixes() async => (await _get('life/fixes')).map(Fix.fromJson).toList();
  @override
  Future<List<Story>> stories() async => (await _get('life/stories')).map(Story.fromJson).toList();
  @override
  Future<List<StorySeries>> storySeries() async => (await _get('life/story-series')).map(StorySeries.fromJson).toList();
  @override
  Future<List<Word>> words() async => (await _get('life/words/all')).map(Word.fromJson).toList();
  @override
  Future<List<SoundPair>> soundPairs() async => (await _get('life/sound-pairs')).map(SoundPair.fromJson).toList();

  @override
  Future<List<GrammarLesson>> grammarLessons() async {
    try {
      final all = <GrammarLesson>[];
      for (var page = 1; page <= 10; page++) {
        final data = await _api.request('grammar/topics?page=$page&pageSize=100');
        final list = data is List
            ? data
            : data is Map
            ? (data['topics'] ?? data['items'])
            : null;
        if (list is! List || list.isEmpty) break;
        all.addAll(list.whereType<Map>().map((m) => GrammarLesson.fromJson(Map<String, dynamic>.from(m))));
        if (list.length < 100) break;
      }
      if (all.isNotEmpty) return all;
    } catch (_) {}
    final local = await AssetContentRepository().grammarLessons();
    return [
      for (final lesson in local)
        GrammarLesson.fromJson({'slug': lesson.slug, 'title': lesson.title, 'bnTitle': lesson.bnTitle, 'level': lesson.level}),
    ];
  }
}
