import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_notes/main.dart' as app;
import 'package:quick_notes/store.dart';
import '../tool/screenshots.dart' as shots;

void main() {
  test('sandbox request, environment fallback and atomic marker updates', () {
    final home = Directory.systemTemp.createTempSync('qn-test-');
    addTearDown(() => home.deleteSync(recursive: true));
    final docs = Directory('${home.path}/Documents')..createSync();
    const token = '0123456789abcdef0123456789abcdef';
    File('${docs.path}/qn-request').writeAsStringSync('dashboard\n$token\n');
    final env = {
      'QN_DIR': docs.path,
      'QN_SCENE': 'dashboard',
      'QN_TOKEN': token,
    };
    final request = shots.readRequest(env, (_) {});
    expect(request.scene, 'dashboard');
    expect(request.token, token);
    expect(request.marker.path, '${docs.path}/qn-$token');
    shots.writeSignal(request.marker, 'START dashboard $token');
    shots.writeSignal(request.marker, 'READY dashboard $token');
    final fallback = shots.readRequest({'HOME': home.path}, (_) {});
    expect(fallback.marker.readAsStringSync(), 'READY dashboard $token');
    expect(
      () => shots.readRequest({...env, 'QN_SCENE': 'note'}, (_) {}),
      throwsStateError,
    );
    expect(
      () => shots.readRequest({...env, 'QN_TOKEN': 'stale'}, (_) {}),
      throwsStateError,
    );
  });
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
        expect(shots.sceneVisible('dashboard'), isTrue);
        if (scene != 'dashboard') expect(shots.sceneVisible(scene), isFalse);
        var rendered = false;
        final rendering = shots.renderScene(scene).then((_) => rendered = true);
        await t.pumpAndSettle();
        expect(rendered, isTrue);
        await rendering;
        if (scene == 'search') {
          expect(find.text('Kitchen shelves'), findsNothing);
          expect(find.text('Weekend'), findsOneWidget);
        }
        expect(shots.sceneVisible(scene), isTrue);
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
