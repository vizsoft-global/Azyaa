// The "Update" button on the Android "new version" popup opened
// https://play.google.com/store/apps/details?id= with no app id after it, so
// the Play Store showed "item not found" instead of the Azyaa listing.
//
// A source test, like the other wiring tests here: the popup cannot be pumped
// without Firebase, and the defect was a wrong constant that compiled and ran.
//
// Run with: flutter test test/android_update_link_test.dart

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const String _popupFile =
    'lib/azyaa_group_b/update_notifier/app_updater_popup_android/app_updater_popup_android_widget.dart';
const String _gradleFile = 'android/app/build.gradle';
const String _referFile =
    'lib/azyaa_group_a/customer/zone/refer_friend/refer_friend_widget.dart';

void main() {
  final popup = File(_popupFile).readAsStringSync();
  final gradle = File(_gradleFile).readAsStringSync();
  final refer = File(_referFile).readAsStringSync();

  final applicationId =
      RegExp(r'applicationId\s+"([^"]+)"').firstMatch(gradle)?.group(1);

  /// Every address the popup hands to launchURL.
  final launched = RegExp(r"launchURL\(\s*'([^']*)'\s*\)")
      .allMatches(popup)
      .map((m) => m.group(1)!)
      .toList();

  test('the Android build has an application id', () {
    expect(applicationId, 'com.azya.app');
  });

  test('the Update button opens the Play Store page of this app', () {
    expect(launched, [
      'https://play.google.com/store/apps/details?id=$applicationId',
    ]);
  });

  test('no Play Store link is left without an app id', () {
    expect(RegExp(r"details\?id='").hasMatch(popup), isFalse);
  });

  test('it is the same link the Refer a friend screen shares', () {
    final shared = RegExp(
      r"androidStoreUrl\s*=\s*'([^']*)'",
    ).firstMatch(refer)?.group(1);
    expect(shared, isNotNull);
    expect(launched, contains(shared));
  });
}
