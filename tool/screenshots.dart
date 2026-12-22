// Simulator-only entry point. The production entry point never imports this.
import 'dart:io';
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

// Interact with the real navigation and text field callbacks.
Element elementOf<T extends Widget>() {
  Element? result;
  void visit(Element node) {
    if (node.widget is T) result = node;
    if (result == null) node.visitChildren(visit);
  }

  visit(WidgetsBinding.instance.rootElement!);
  return result ?? (throw StateError('Missing $T'));
}

void selectScene(String scene) {
  final nav = elementOf<NavigationBar>().widget as NavigationBar;
  final routeContext = elementOf<Scaffold>();
  switch (scene) {
    case 'dashboard':
      return;
    case 'checklists':
      nav.onDestinationSelected!(2);
    case 'settings':
      nav.onDestinationSelected!(3);
    case 'note':
      app.push(routeContext, app.Editor(app.book.entries.first));
    case 'checklist':
      app.push(routeContext, app.Editor(app.book.entries[1]));
    case 'categories':
      app.push(routeContext, const app.Categories());
    case 'search':
      app.push(routeContext, const app.Library('Search'));
    default:
      throw ArgumentError(scene);
  }
}

void fillSearch() {
  final field = elementOf<EditableText>().widget as EditableText;
  field.controller.text = 'Weekend';
  field.onChanged!('Weekend');
  field.focusNode.unfocus();
}

Future<void> main() async {
  final env = Platform.environment;
  final scene = env['QN_SCENE']!;
  final token = env['QN_TOKEN']!;
  WidgetsFlutterBinding.ensureInitialized();
  var failed = false;
  final report = FlutterError.onError;
  FlutterError.onError = (details) {
    failed = true;
    report?.call(details);
  };
  app.store = Store(examples(), (_) async {});
  runApp(const app.NotesApp());
  final binding = WidgetsBinding.instance;
  await binding.waitUntilFirstFrameRasterized;
  await binding.endOfFrame;
  selectScene(scene);
  await Future<void>.delayed(const Duration(milliseconds: 900));
  if (scene == 'search') fillSearch();
  await Future<void>.delayed(const Duration(milliseconds: 700));
  await binding.endOfFrame;
  if (failed) throw StateError('Flutter error rendering $scene');
  await File('${Directory.systemTemp.path}/qn-$token').writeAsString(scene);
}
