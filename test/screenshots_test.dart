import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_notes/main.dart' as app;
import 'package:quick_notes/store.dart';
import '../tool/screenshots.dart' as shots;

void main() {
  for (final (name, size, scale) in [
    ('phone', const Size(1320, 2868), 3.0),
    ('tablet', const Size(2064, 2752), 2.0),
  ]) {
    for (final scene in shots.scenes) {
      testWidgets('$name $scene', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = scale;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        app.store = Store(shots.examples(), (_) async {});
        await t.pumpWidget(const app.NotesApp());
        await t.pumpAndSettle();
        shots.selectScene(scene);
        await t.pumpAndSettle();
        if (scene == 'search') {
          shots.fillSearch();
          await t.pumpAndSettle();
          expect(find.text('Kitchen shelves'), findsNothing);
          expect(find.text('Weekend'), findsOneWidget);
        }
        final expected = switch (scene) {
          'dashboard' => 'Capture something',
          'note' => 'Weekend in Portland',
          'checklists' => 'New list',
          'checklist' => 'Train tickets',
          'categories' => 'Personal',
          'search' => 'Weekend packing list',
          'settings' => 'Dark mode',
          _ => throw ArgumentError(scene),
        };
        expect(find.text(expected), findsWidgets);
        expect(t.takeException(), isNull);
      });
    }
  }
}
