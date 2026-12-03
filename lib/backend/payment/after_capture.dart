// What happens when the order's bookkeeping fails after the payment was taken.
//
// The payment checker updates stock, sales records, the coupon, the cart and
// the confirmation email on the phone, one cart line at a time, after the
// payment is captured. If any of those steps throws, the customer used to be
// left on the "Verifying payment" screen for good although the order was
// already paid. The checker now catches the failure, leaves a note on the
// order for staff, and still shows the Thank You page.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

String _cut(String text, int max) =>
    text.length <= max ? text : text.substring(0, max);

/// The note written on the order: what failed and where.
Map<String, dynamic> afterCaptureFailureNote(Object error, StackTrace stack) => {
      'app_step': 'after_payment_bookkeeping',
      'message': _cut(error.toString(), 500),
      'where': _cut(stack.toString(), 1500),
    };

/// Leaves the note on the order. Never throws: the customer's next screen must
/// not depend on it.
Future<void> recordAfterCaptureFailure(
    DocumentReference? order, Object error, StackTrace stack) async {
  debugPrint('After-payment bookkeeping failed: $error');
  if (order == null) return;
  try {
    await order.update({
      'app_after_payment_error': {
        ...afterCaptureFailureNote(error, stack),
        'at': FieldValue.serverTimestamp(),
      },
    });
  } catch (_) {
    // Nothing more can be done from the phone.
  }
}
