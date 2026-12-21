import 'dart:convert';

import 'package:english_fluency_mobile/data/auth.dart';
import 'package:english_fluency_mobile/data/billing.dart';
import 'package:english_fluency_mobile/data/content_repository.dart';
import 'package:english_fluency_mobile/data/models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('envelope, bearer token and pro required', () async {
    final repo = ApiContentRepository(
      'https://example.test',
      token: 'abc',
      client: MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer abc');
        if (request.url.path.endsWith('/stories/x')) return http.Response(jsonEncode({'success': false, 'code': 'PRO_REQUIRED'}), 403);
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {'id': 'a', 'locked': true},
            ],
          }),
          200,
        );
      }),
    );
    expect((await repo.stories()).single.locked, true);
    await expectLater(repo.storyById('x'), throwsA(isA<ProRequiredException>()));
  });
  test('stripped content parses safely and story words override global words', () {
    final j = <String, dynamic>{
      'locked': true,
      'meanings': null,
      'paragraphs': null,
      'steps': null,
      'variants': null,
      'lines': null,
      'rules': null,
      'quiz': null,
    };
    expect(Word.fromJson(j).bnMeaning, '');
    expect(Story.fromJson(j).paragraphs, isEmpty);
    expect(Rehearsal.fromJson(j).lines, isEmpty);
    expect(Mission.fromJson(j).steps, isEmpty);
    expect(Phrase.fromJson(j).variants, isEmpty);
    expect(Fix.fromJson(j).locked, true);
    expect(SoundPair.fromJson(j).locked, true);
    expect(GrammarLesson.fromJson(j).quiz, isEmpty);
    expect(StorySeries.fromJson(j).locked, true);
    final story = Story.fromJson({
      'storyWords': [
        {
          'id': 'w',
          'meanings': [
            {'bnMeaning': 'অর্থ'},
          ],
        },
      ],
    });
    final global = Word.fromJson({'id': 'w', 'locked': true});
    final index = {global.id: global, for (final word in story.storyWords) word.id: word};
    expect(index['w']!.bnMeaning, 'অর্থ');
  });
  test('billing responses parse', () {
    final plans = BillingPlansResponse.fromJson({
      'plans': [
        {'code': 'PRO', 'amountBdt': 100},
      ],
      'bkash': {'number': '123'},
    });
    expect(plans.plans.single.amountBdt, 100);
    expect(plans.bkash['number'], '123');
    final payments = MyPaymentsResponse.fromJson({
      'membership': {'isProActive': true},
      'payments': [
        {'transactionId': 'xyz', 'status': 'PENDING'},
      ],
    });
    expect(payments.payments.single.status, 'PENDING');
    expect(payments.membership['isProActive'], true);
  });
  for (final unauthorized in [true, false]) {
    test(unauthorized ? '401 clears token' : 'network error preserves token', () async {
      SharedPreferences.setMockInitialValues({
        'accessToken': 'saved',
        'authUser': jsonEncode({'id': 'u', 'name': 'Cached'}),
      });
      final container = ProviderContainer(
        overrides: [
          authHttpClientProvider.overrideWithValue(
            MockClient((_) async {
              if (!unauthorized) throw http.ClientException('offline');
              return http.Response(jsonEncode({'success': false, 'message': 'Unauthorized'}), 401);
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      final state = await container.read(authProvider.future);
      final prefs = await SharedPreferences.getInstance();
      expect(state.token, unauthorized ? null : 'saved');
      expect(prefs.getString('accessToken'), unauthorized ? null : 'saved');
      if (!unauthorized) expect(state.user?.name, 'Cached');
    });
  }
}
