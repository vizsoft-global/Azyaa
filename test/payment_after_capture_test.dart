// Tests for tester report 29: after a payment is captured the app does the
// order's bookkeeping on the phone. If any step of that fails, the customer
// must still reach the Thank You page, and the failure must be left on the
// order for staff instead of vanishing.
//
// Run with: flutter test test/payment_after_capture_test.dart

import 'dart:io';

import 'package:azyaa/backend/payment/after_capture.dart';
import 'package:flutter_test/flutter_test.dart';

const String _checker =
    'lib/azyaa_group_a/payment/payment_checker/payment_checker_widget.dart';

void main() {
  group('the note left on the order', () {
    test('names the failure and where it happened, cut to a safe length', () {
      final note = afterCaptureFailureNote(
          StateError('no inventory'), StackTrace.fromString('#0 a\n#1 b\n' * 400));
      expect(note['message'], contains('no inventory'));
      expect((note['where'] as String).length, lessThanOrEqualTo(1500));
      expect((note['where'] as String), startsWith('#0 a'));
      expect(note['app_step'], 'after_payment_bookkeeping');
    });
    test('a very long message is cut too', () {
      final note = afterCaptureFailureNote('x' * 5000, StackTrace.empty);
      expect((note['message'] as String).length, lessThanOrEqualTo(500));
    });
  });

  group('the payment checker', () {
    final source = File(_checker).readAsStringSync();
    test('guards the bookkeeping on all three payment routes', () {
      expect('// after-capture guard: begin'.allMatches(source).length, 3);
      expect('// after-capture guard: end'.allMatches(source).length, 3);
      expect('recordAfterCaptureFailure('.allMatches(source).length, 3);
    });
    test('each guard ends right before the Thank You page', () {
      final ends = RegExp(
              r'// after-capture guard: end\s+context\.goNamed\(\s+SuccessWidget\.routeName')
          .allMatches(source)
          .length;
      expect(ends, 3);
    });
    test('each guard starts after the timer is stopped', () {
      final starts = RegExp(
              r'_model\.instantTimer\?\.cancel\(\);\s+// after-capture guard: begin\s+try \{')
          .allMatches(source)
          .length;
      expect(starts, 3);
    });
  });
}
