// Source check for the search icon in the shared top bar.
//
// The icon used to open an unfinished "Search Result" popup with no text
// field. It must open the same search page Home opens. The bar is shared by
// the Shop listing, Shortlist, Membership and Membership Plan pages, so one
// check covers all four.
//
// Run with: flutter test test/app_bar_search_wiring_test.dart

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const String _barFile =
    'lib/azyaa_group_a/home/components/bar/universal_app_bar/universal_app_bar_widget.dart';

const String _searchFile =
    'lib/azyaa_group_a/home/main/home_search/home_search_widget.dart';

void main() {
  final source = File(_barFile).readAsStringSync();

  test('the bar no longer opens the unfinished search popup', () {
    expect(source.contains('SearchWidget()'), isFalse);
    expect(source.contains("'/ui/search/search_widget.dart'"), isFalse);
  });

  test('the search icon opens the search page Home uses', () {
    final icon = source.indexOf('FFIcons.ksearch');
    expect(icon, greaterThan(0));
    final next = source.indexOf('HomeSearchWidget.routeName', icon);
    expect(next, greaterThan(icon));
    // ...and it is this icon's own handler, not a later button's.
    expect(source.substring(icon, next).contains('FlutterFlowIconButton('),
        isFalse);
  });

  test('the search icon is shown to signed-in users only', () {
    // The search page needs a sign-in, so a guest tapping the icon was
    // thrown to the entry screen.
    final icon = source.indexOf('FFIcons.ksearch');
    final guard = source.lastIndexOf('if (', icon);
    final condition = source.substring(guard, source.indexOf('\n', guard));
    expect(condition.contains('loggedIn'), isTrue);
    expect(condition.contains('widget.searchIconStatus == true'), isTrue);
  });

  test('the search page\'s back chevron returns to the page it came from', () {
    final search = File(_searchFile).readAsStringSync();
    final chevron = search.indexOf('Icons.chevron_left');
    expect(chevron, greaterThan(0));
    final handler = search.substring(chevron, search.indexOf('Expanded(', chevron));
    final pop = handler.indexOf('context.canPop()');
    expect(pop, greaterThan(0));
    // Home stays the fallback when there is nothing to go back to.
    expect(handler.indexOf('HomeWidget.routeName'), greaterThan(pop));
  });
}
