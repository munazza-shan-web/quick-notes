import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_notes/main.dart';
import 'package:quick_notes/store.dart';

void main() {
  test(
    'save queue persists final edit and failed restore retains data',
    () async {
      String raw = '';
      bool fail = false;
      final s = Store(Journal(), (v) async {
        await Future<void>.delayed(Duration.zero);
        if (fail) throw StateError('full');
        raw = v;
      });
      final e = Entry(false)..title = 'Old';
      s.save(e);
      e.title = 'Latest';
      s.save(e);
      await s.pending;
      expect(Journal.decode(raw).entries.single.title, 'Latest');
      fail = true;
      expect(await s.restore(Journal()), isFalse);
      expect(s.data.entries.single, e);
    },
  );
  testWidgets('small phone onboarding, edit, return, settings', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    store = Store(Journal()..haptics = false, (_) async {});
    await t.pumpWidget(const NotesApp());
    await t.pumpAndSettle();
    expect(find.textContaining('in Notezy.'), findsOneWidget);
    await t.ensureVisible(find.text('Skip'));
    await t.pumpAndSettle();
    await t.tap(find.text('Skip'));
    await t.pumpAndSettle();
    expect(find.text('Notezy'), findsOneWidget);
    await t.tap(find.text('Note'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).first, 'Trip');
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    expect(book.entries.single.title, 'Trip');
    await t.tap(find.byIcon(Icons.tune));
    await t.pumpAndSettle();
    await t.tap(find.text('Dark mode'));
    await t.pumpAndSettle();
    expect(book.dark, isTrue);
    expect(t.takeException(), isNull);
  });
}
