// Simulator-only entry point. The production entry point never imports this.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:quick_notes/main.dart' as app;
import 'package:quick_notes/store.dart';

const scenes = [
  'dashboard',
  'note',
  'checklists',
  'checklist',
  'categories',
  'search',
  'settings',
];

Journal examples() {
  final journal = Journal()
    ..started = true
    ..haptics = false;
  journal.categories.addAll(['Travel', 'Home', 'Books']);
  void add(
    String title,
    String category,
    int color,
    String body, [
    List<String>? tasks,
    int done = 0,
  ]) {
    final time = DateTime(2026, 6, 12, 9, 35 - 14 * journal.entries.length);
    final e = Entry(tasks != null)
      ..title = title
      ..body = body
      ..category = category
      ..color = color
      ..created = time.subtract(const Duration(days: 1))
      ..modified = time;
    if (tasks != null) {
      for (final (index, task) in tasks.indexed) {
        e.tasks.add(Task(task, index < done));
      }
    }
    journal.entries.add(e);
  }

  add(
    'Weekend in Portland',
    'Travel',
    0,
    'Friday evening\nMeet Maya at the station at 6:15. Walk to dinner on Division Street.\n\n'
        'Saturday morning\nCoffee and pastries at the farmers market, then a long walk through the rose garden.\n\n'
        'Sunday afternoon\nBrowse the shelves at Powell\'s and pick out a new cookbook before the train home.',
  );
  journal.entries.first
    ..pin = true
    ..star = true;
  add('Weekend packing list', 'Personal', 1, '', [
    'Train tickets',
    'Phone charger',
    'Rain jacket',
    'Walking shoes',
    'Water bottle',
    'Paperback for the ride',
    'Camera and spare battery',
  ], 3);
  add(
    'Kitchen shelves',
    'Home',
    2,
    'Measure the space above the coffee maker. Look for oak shelves with brass brackets.',
  );
  add('Market basket', 'Shopping', 3, '', [
    'Sourdough',
    'Peaches',
    'Fresh basil',
    'Mozzarella',
    'Olive oil',
  ], 2);
  add(
    'Weekend brunch',
    'Ideas',
    4,
    'Lemon pancakes, berries and cold brew. Ask Leo to bring a few records.',
  );
  add('Monday team sync', 'Work', 0, '', [
    'Review sketches',
    'Confirm launch date',
    'Share meeting notes',
  ], 1);
  add('Summer reading', 'Books', 1, '', [
    'The Secret Garden',
    'Little Women',
    'Treasure Island',
  ], 1);
  add(
    'Weekend photo walk',
    'Study',
    2,
    'Practice reflections by the river. Try a slower shutter speed at sunset.',
  );
  return journal;
}

// Both the simulator and local regression tests exercise these same gestures.
Future<void> openScene(WidgetTester tester, String scene) async {
  app.store = Store(examples(), (_) async {});
  await tester.pumpWidget(const app.NotesApp());
  await tester.pumpAndSettle();

  Future<void> tap(Finder target) async {
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  switch (scene) {
    case 'dashboard':
      break;
    case 'note':
      await tap(find.text('Weekend in Portland'));
    case 'checklists':
    case 'checklist':
      await tap(find.byIcon(Icons.checklist_rounded));
      if (scene == 'checklist') await tap(find.text('Weekend packing list'));
    case 'categories':
      await tap(find.byTooltip('Collections'));
      await tap(find.widgetWithText(PopupMenuItem<String>, 'Categories'));
    case 'search':
      await tap(find.byTooltip('Search'));
      await tester.enterText(find.byType(TextField), 'Weekend');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    case 'settings':
      await tap(find.byIcon(Icons.tune));
    default:
      throw ArgumentError(scene);
  }
  verifyScene(tester, scene);
}

void verifyScene(WidgetTester tester, String scene) {
  final (screen, label) = switch (scene) {
    'dashboard' => (app.Library, 'Capture something'),
    'note' => (app.Editor, 'Weekend in Portland'),
    'checklists' => (app.Library, 'New list'),
    'checklist' => (app.Editor, 'Train tickets'),
    'categories' => (app.Categories, 'Personal'),
    'search' => (app.Library, 'Weekend packing list'),
    'settings' => (app.Settings, 'Dark mode'),
    _ => throw ArgumentError(scene),
  };
  final target = find.descendant(
    of: find.byType(screen),
    matching: find.text(label),
  );
  expect(target, findsOneWidget, reason: scene);
  final context = tester.element(target);
  expect(ModalRoute.of(context)?.isCurrent, isTrue);
  expect(
    (Offset.zero & MediaQuery.sizeOf(context)).contains(
      tester.getCenter(target),
    ),
    isTrue,
  );
  expect(tester.view.viewInsets.bottom, 0);
  expect(find.byType(ErrorWidget), findsNothing);
  if (scene == 'search') {
    expect(find.text('Weekend'), findsOneWidget);
    expect(find.text('Kitchen shelves'), findsNothing);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isFalse,
    );
  }
}

String filename(String scene) =>
    '${(scenes.indexOf(scene) + 1).toString().padLeft(2, '0')}-$scene';
