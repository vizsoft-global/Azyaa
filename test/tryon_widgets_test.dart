// Render tests for the hand-written try-on pieces that need no Firebase:
// the "try-on failed" view and the "switched off" notice.
//
// Run with: flutter test test/tryon_widgets_test.dart

import 'package:azyaa/backend/virtual_try_on/tryon_service.dart';
import 'package:azyaa/custom_code/widgets/tryon_widgets.dart';
import 'package:azyaa/flutter_flow/internationalization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Widget child,
    {String language = 'en'}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(language),
      localizationsDelegates: const [
        FFLocalizationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('ar')],
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
  await tester.pump();
}

void main() {
  group('TryonFailedView', () {
    testWidgets('shows the sentence for the failure and a Try again button',
        (tester) async {
      await _pump(
        tester,
        TryonFailedView(errorCode: 'blocked', onRetry: () async {}),
      );

      expect(
          find.text('This photo could not be used. Please try another photo.'),
          findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('Arabic', (tester) async {
      await _pump(
        tester,
        TryonFailedView(errorCode: 'timeout', onRetry: () async {}),
        language: 'ar',
      );

      expect(find.text(tryonErrorText('timeout', 'ar')), findsOneWidget);
      expect(find.text('حاول مرة أخرى'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
    });

    testWidgets('Try again calls the retry once', (tester) async {
      var calls = 0;
      await _pump(
        tester,
        TryonFailedView(
          errorCode: 'provider_error',
          onRetry: () async => calls++,
        ),
      );

      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump();

      expect(calls, 1);
    });

    testWidgets('a refused retry shows why, in plain words', (tester) async {
      await _pump(
        tester,
        TryonFailedView(
          errorCode: 'timeout',
          onRetry: () async => throw const TryonRefusal('no_credits'),
        ),
      );

      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump();

      expect(find.text('You do not have enough credits for a try-on.'),
          findsOneWidget);
      // The button is back, so the customer can try once more.
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('no retry given: no Try again button, Close still works',
        (tester) async {
      var closed = false;
      await _pump(
        tester,
        TryonFailedView(errorCode: 'unknown', onClose: () => closed = true),
      );

      expect(find.text('Try again'), findsNothing);
      expect(find.text('Something went wrong. Please try again.'),
          findsOneWidget);
      await tester.tap(find.text('Close'));
      expect(closed, isTrue);
    });
  });

  testWidgets('TryonDisabledNotice says try-on is switched off',
      (tester) async {
    await _pump(tester, const TryonDisabledNotice());

    expect(find.text('Try-on is switched off for now.'), findsOneWidget);
  });
}
