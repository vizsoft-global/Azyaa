// Unit tests for the pure parts of the virtual try-on service.
//
// No Firebase, no network. Run with
//   flutter test test/tryon_service_test.dart
//
// What is pinned here:
//  - a `tryon_requests` record with missing or odd fields still reads safely,
//  - which statuses mean "finished" (so the waiting screen knows when to stop),
//  - every refusal and failure code has a plain sentence in English and Arabic,
//    and none of them mentions keys, providers or models to a customer.

import 'package:azyaa/backend/virtual_try_on/tryon_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TryonRequestSnapshot.fromMap', () {
    test('reads a full record', () {
      final snap = TryonRequestSnapshot.fromMap({
        'status': 'failed',
        'result': 'https://example.com/r.png',
        'error': 'provider said no',
        'error_code': 'blocked',
        'credits_charged': 2,
        'kind': 'wishlist',
      });
      expect(snap.status, 'failed');
      expect(snap.result, 'https://example.com/r.png');
      expect(snap.error, 'provider said no');
      expect(snap.errorCode, 'blocked');
      expect(snap.creditsCharged, 2);
      expect(snap.kind, 'wishlist');
    });

    test('a missing record reads as empty, not as a crash', () {
      final snap = TryonRequestSnapshot.fromMap(null);
      expect(snap.status, '');
      expect(snap.result, '');
      expect(snap.error, '');
      expect(snap.errorCode, '');
      expect(snap.creditsCharged, 0);
      expect(snap.kind, 'manual');
    });

    test('missing fields get safe defaults', () {
      final snap = TryonRequestSnapshot.fromMap({'status': 'pending'});
      expect(snap.status, 'pending');
      expect(snap.result, '');
      expect(snap.error, '');
      expect(snap.errorCode, '');
      expect(snap.creditsCharged, 0);
      expect(snap.kind, 'manual');
    });

    test('old records written by the app (no kind, no credits) still read', () {
      final snap = TryonRequestSnapshot.fromMap({
        'id': 'abc',
        'status': 'completed',
        'result': 'https://example.com/old.png',
        'user_id': 'u1',
      });
      expect(snap.status, 'completed');
      expect(snap.result, 'https://example.com/old.png');
      expect(snap.kind, 'manual');
    });

    test('wrong types do not throw', () {
      final snap = TryonRequestSnapshot.fromMap({
        'status': 7,
        'result': null,
        'error': ['x'],
        'error_code': 3,
        'credits_charged': '2',
        'kind': null,
      });
      expect(snap.status, '');
      expect(snap.result, '');
      expect(snap.error, '');
      expect(snap.errorCode, '');
      expect(snap.creditsCharged, 0);
      expect(snap.kind, 'manual');
    });

    test('credits written as a decimal number are read as a whole number', () {
      expect(
        TryonRequestSnapshot.fromMap({'credits_charged': 1.0}).creditsCharged,
        1,
      );
    });

    test('status helpers', () {
      expect(TryonRequestSnapshot.fromMap({'status': 'pending'}).isWaiting,
          isTrue);
      expect(TryonRequestSnapshot.fromMap({'status': 'processing'}).isWaiting,
          isTrue);
      expect(TryonRequestSnapshot.fromMap({'status': 'completed'}).isWaiting,
          isFalse);
      expect(TryonRequestSnapshot.fromMap({'status': 'completed'}).isCompleted,
          isTrue);
      expect(
          TryonRequestSnapshot.fromMap({'status': 'failed'}).isFailed, isTrue);
      expect(TryonRequestSnapshot.fromMap(null).isWaiting, isFalse);
    });
  });

  group('isTerminal', () {
    test('pending is not finished', () => expect(isTerminal('pending'), isFalse));
    test('processing is not finished',
        () => expect(isTerminal('processing'), isFalse));
    test('completed is finished', () => expect(isTerminal('completed'), isTrue));
    test('failed is finished', () => expect(isTerminal('failed'), isTrue));
    test('archived is finished', () => expect(isTerminal('archived'), isTrue));
    test('an unknown or empty status is not treated as finished', () {
      expect(isTerminal(''), isFalse);
      expect(isTerminal(null), isFalse);
      expect(isTerminal('something_new'), isFalse);
    });
  });

  group('tryonErrorText', () {
    const refusalCodes = [
      'disabled',
      'no_model',
      'no_credits',
      'in_flight',
      'bad_input',
    ];
    const errorCodes = [
      'invalid_key',
      'rate_limited',
      'blocked',
      'provider_error',
      'timeout',
      'no_image',
    ];
    final arabicLetters = RegExp(r'[؀-ۿ]');
    final latinLetters = RegExp(r'[A-Za-z]');

    for (final code in [...refusalCodes, ...errorCodes]) {
      test('$code has an English sentence', () {
        final text = tryonErrorText(code, 'en');
        expect(text.trim(), isNotEmpty);
        expect(text, isNot(matches(arabicLetters)));
        expect(text.trim().endsWith('.'), isTrue);
      });

      test('$code has an Arabic sentence', () {
        final text = tryonErrorText(code, 'ar');
        expect(text.trim(), isNotEmpty);
        expect(arabicLetters.hasMatch(text), isTrue);
        expect(latinLetters.hasMatch(text), isFalse,
            reason: 'Arabic text should not carry English words');
      });

      test('$code never tells the customer about keys or providers', () {
        final text = tryonErrorText(code, 'en').toLowerCase();
        for (final word in [
          'key',
          'provider',
          'model',
          'gemini',
          'openai',
          'google',
          'api',
          'server',
        ]) {
          expect(text.contains(word), isFalse, reason: '"$word" in "$text"');
        }
        final arabic = tryonErrorText(code, 'ar');
        for (final word in ['مفتاح', 'مزود', 'نموذج', 'خادم']) {
          expect(arabic.contains(word), isFalse, reason: '"$word" in "$arabic"');
        }
      });
    }

    test('exact English wording the brief asked for', () {
      const unavailable =
          'Try-on is not available right now. Please try again later.';
      expect(tryonErrorText('invalid_key', 'en'), unavailable);
      expect(tryonErrorText('provider_error', 'en'), unavailable);
      expect(tryonErrorText('no_model', 'en'), unavailable);
      expect(tryonErrorText('blocked', 'en'),
          'This photo could not be used. Please try another photo.');
      expect(tryonErrorText('disabled', 'en'),
          'Try-on is switched off for now.');
    });

    test('each kind of problem reads differently', () {
      final texts = {
        for (final code in [
          'disabled',
          'no_credits',
          'in_flight',
          'bad_input',
          'rate_limited',
          'blocked',
          'timeout',
          'no_image',
          'invalid_key',
        ])
          tryonErrorText(code, 'en'),
      };
      expect(texts.length, 9);
    });

    test('an unknown, empty or missing code gets a general sentence', () {
      for (final code in <String?>['', null, 'brand_new_code']) {
        expect(tryonErrorText(code, 'en'),
            'Something went wrong. Please try again.');
        expect(arabicLetters.hasMatch(tryonErrorText(code, 'ar')), isTrue);
      }
    });

    test('Arabic is picked for any Arabic locale, English for everything else',
        () {
      final ar = tryonErrorText('blocked', 'ar');
      expect(tryonErrorText('blocked', 'ar_SA'), ar);
      expect(tryonErrorText('blocked', 'fr'), tryonErrorText('blocked', 'en'));
      expect(tryonErrorText('blocked', ''), tryonErrorText('blocked', 'en'));
    });
  });

  group('tryonRefusalCode', () {
    test('takes the code from the error details', () {
      expect(
        tryonRefusalCode(
            functionsCode: 'failed-precondition',
            details: {'code': 'no_credits'}),
        'no_credits',
      );
    });

    test('an invalid-argument error without details is bad input', () {
      expect(tryonRefusalCode(functionsCode: 'invalid-argument'), 'bad_input');
    });

    test('anything else without a code is unknown', () {
      expect(tryonRefusalCode(functionsCode: 'internal'), 'unknown');
      expect(tryonRefusalCode(functionsCode: 'unauthenticated'), 'unknown');
      expect(
        tryonRefusalCode(
            functionsCode: 'failed-precondition', details: 'oops'),
        'unknown',
      );
      expect(
        tryonRefusalCode(
            functionsCode: 'failed-precondition', details: {'code': 5}),
        'unknown',
      );
    });
  });

  group('TryonPublicSettings.fromMap', () {
    test('reads the published settings', () {
      final s = TryonPublicSettings.fromMap({
        'enabled': false,
        'credit_cost_hint': 3,
        'wishlist_preview_enabled': true,
      });
      expect(s.enabled, isFalse);
      expect(s.creditCostHint, 3);
      expect(s.wishlistPreviewEnabled, isTrue);
    });

    test('nothing published: try-on stays on, 1 credit, previews hidden', () {
      final s = TryonPublicSettings.fromMap(null);
      expect(s.enabled, isTrue);
      expect(s.creditCostHint, 1);
      expect(s.wishlistPreviewEnabled, isFalse);
    });

    test('a missing, zero, negative or odd cost falls back to 1', () {
      expect(TryonPublicSettings.fromMap({}).creditCostHint, 1);
      expect(
          TryonPublicSettings.fromMap({'credit_cost_hint': 0}).creditCostHint,
          1);
      expect(
          TryonPublicSettings.fromMap({'credit_cost_hint': -2}).creditCostHint,
          1);
      expect(
          TryonPublicSettings.fromMap({'credit_cost_hint': 'x'}).creditCostHint,
          1);
      expect(
          TryonPublicSettings.fromMap({'credit_cost_hint': 2.0}).creditCostHint,
          2);
    });

    test('previews show only when the setting is exactly true', () {
      expect(
          TryonPublicSettings.fromMap({'wishlist_preview_enabled': 'true'})
              .wishlistPreviewEnabled,
          isFalse);
      expect(TryonPublicSettings.fromMap({}).wishlistPreviewEnabled, isFalse);
    });
  });

  group('tryonCreditHintText', () {
    test('English', () {
      expect(tryonCreditHintText(1, 'en'), ' (-1 credit)');
      expect(tryonCreditHintText(2, 'en'), ' (-2 credits)');
    });

    test('Arabic', () {
      expect(tryonCreditHintText(1, 'ar'), ' (-1 رصيد)');
      expect(tryonCreditHintText(3, 'ar'), ' (-3 رصيد)');
    });
  });

  group('TryonCreateResult.fromMap', () {
    test('reads the answer of the create call', () {
      final r = TryonCreateResult.fromMap({
        'request_id': 'req1',
        'status': 'pending',
        'credits_charged': 1,
        'credit_balance': 4,
      });
      expect(r.requestId, 'req1');
      expect(r.creditsCharged, 1);
      expect(r.creditBalance, 4);
    });

    test('missing numbers read as zero, a missing id as empty', () {
      final r = TryonCreateResult.fromMap({});
      expect(r.requestId, '');
      expect(r.creditsCharged, 0);
      expect(r.creditBalance, 0);
    });
  });
}
