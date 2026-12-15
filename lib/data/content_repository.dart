import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../app/config.dart';
import 'models.dart';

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
}

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ApiContentRepository implements ContentRepository {
  ApiContentRepository(this.baseUrl, {http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  /// GET a `{ success, data }` envelope and return `data` as a list.
  Future<List<Json>> _get(String path) async {
    final uri = Uri.parse('${baseUrl.replaceAll(RegExp(r'/$'), '')}/$path');
    final http.Response response;
    try {
      response = await _client.get(uri);
    } catch (_) {
      throw ApiException('Cannot reach the server at $baseUrl.');
    }
    if (response.statusCode != 200) throw ApiException('The server answered ${response.statusCode}.');
    final body = await compute(jsonDecode, utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final data = body['data'];
    if (body['success'] != true || data is! List) throw ApiException('Unexpected response from the server.');
    return data.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList();
  }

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

  /// The API serves lessons one at a time; the list comes from the bundled export's slugs.
  @override
  Future<List<GrammarLesson>> grammarLessons() async {
    final local = await AssetContentRepository().grammarLessons();
    final remote = <GrammarLesson>[];
    for (final lesson in local) {
      try {
        final uri = Uri.parse('${baseUrl.replaceAll(RegExp(r'/$'), '')}/life/grammar-lessons/${lesson.slug}');
        final response = await _client.get(uri);
        final body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        remote.add(GrammarLesson.fromJson((body['data'] as Map).cast<String, dynamic>()));
      } catch (_) {
        remote.add(lesson);
      }
    }
    return remote;
  }
}
