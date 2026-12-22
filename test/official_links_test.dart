import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_notes/main.dart';

void main() {
  testWidgets('About exposes official pages and offline help', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Info('About Notezy')));
    await tester.pumpAndSettle();
    expect(information.first, 'About Notezy');
    expect(find.text('Notezy'), findsOneWidget);
    expect(find.text('App Store: Notezy: Quick Notes'), findsOneWidget);
    const pages = {
      'Privacy Policy': 'https://appsubmit.io/a/quicknotesbyus/privacy',
      'Terms of Use': 'https://appsubmit.io/a/quicknotesbyus/terms',
      'Support': 'https://appsubmit.io/a/quicknotesbyus/support',
    };
    expect(officialPages, pages);
    for (final label in pages.keys) {
      final finder = find.widgetWithText(ListTile, label);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      expect(tester.widget<ListTile>(finder).onTap, isNotNull);
    }
    for (final label in information.skip(1)) {
      await tester.scrollUntilVisible(find.text(label), 100);
      expect(find.text(label), findsOneWidget);
    }
  });
}
