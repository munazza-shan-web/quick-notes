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

bool sceneVisible(String scene) {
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
  bool match = false;
  bool query = false;
  void visit(Element e) {
    final widget = e.widget;
    if (widget is Offstage && widget.offstage) return;
    final text = switch (widget) {
      Text t => t.data,
      EditableText t => t.controller.text,
      _ => null,
    };
    if (text == expected || text == 'Weekend') {
      if (scene == 'categories' &&
          e.findAncestorWidgetOfExactType<app.Categories>() == null)
        return;
      final box = e.findRenderObject();
      if (box is RenderBox &&
          box.attached &&
          box.hasSize &&
          !box.size.isEmpty &&
          (box.localToGlobal(Offset.zero) & box.size).overlaps(
            Offset.zero & MediaQuery.sizeOf(e),
          ) &&
          ModalRoute.isCurrentOf(e) == true) {
        if (text == expected && (scene != 'note' || widget is EditableText))
          match = true;
        if (widget is EditableText &&
            text == 'Weekend' &&
            !widget.focusNode.hasFocus)
          query = true;
      }
    }
    e.visitChildren(visit);
  }

  visit(WidgetsBinding.instance.rootElement!);
  return match && (scene != 'search' || query);
}

Future<void> settle(String scene) async {
  final binding = WidgetsBinding.instance;
  var stable = 0;
  final elapsed = Stopwatch()..start();
  while (stable < 3) {
    await binding.endOfFrame;
    if (elapsed.elapsed > const Duration(seconds: 15)) {
      throw StateError('Scene did not settle: $scene');
    }
    final ready =
        binding.transientCallbackCount == 0 &&
        binding.platformDispatcher.views.first.viewInsets.bottom == 0 &&
        sceneVisible(scene);
    stable = ready ? stable + 1 : 0;
  }
}

Future<void> renderScene(String scene) async {
  final binding = WidgetsBinding.instance;
  await settle('dashboard');
  selectScene(scene);
  if (scene == 'search') {
    await binding.endOfFrame;
    fillSearch();
  }
  await settle(scene);
}

({String scene, String token, File marker}) readRequest(
  Map<String, String> env,
  void Function(String) log,
) {
  final home = env['HOME'];
  final dir = env['QN_DIR'] ?? '$home/Documents';
  log(
    'home=$home tmp=${Directory.systemTemp.path} dir=$dir '
    'scene=${env["QN_SCENE"]} token=${env["QN_TOKEN"]}',
  );
  final request = File('$dir/qn-request').readAsLinesSync();
  final scene = request.first;
  final token = request.last;
  if (request.length != 2 ||
      !scenes.contains(scene) ||
      !RegExp(r'^[a-f0-9]{32}$').hasMatch(token)) {
    throw FormatException('Invalid simulator request');
  }
  final marker = File('$dir/qn-$token');
  if ((env['QN_SCENE'] ?? scene) != scene ||
      (env['QN_TOKEN'] ?? token) != token) {
    throw StateError('Environment does not match sandbox request');
  }
  return (scene: scene, token: token, marker: marker);
}

void writeSignal(File file, String state) {
  final staging = File('${file.path}.part');
  staging.writeAsStringSync(state, flush: true);
  staging.renameSync(file.path);
}

Future<void> main() async {
  void log(String line) => print('QN[$pid] $line');
  log('entry');
  File? marker;
  var failed = false;
  void signal(String state) {
    writeSignal(marker!, state);
    log(state);
  }

  void fail(Object error, StackTrace? stack) {
    failed = true;
    log('ERROR $error\n$stack');
    if (marker != null) {
      try {
        signal('ERROR $error');
      } catch (e) {
        log('marker write failed: $e');
      }
    }
  }

  try {
    final binding = WidgetsFlutterBinding.ensureInitialized();
    final report = FlutterError.onError;
    FlutterError.onError = (details) {
      fail(details.exception, details.stack);
      report?.call(details);
    };
    binding.platformDispatcher.onError = (error, stack) {
      fail(error, stack);
      return true;
    };
    final env = Platform.environment;
    final request = readRequest(env, log);
    final (scene, token) = (request.scene, request.token);
    marker = request.marker;
    signal('START $scene $token');
    app.store = Store(examples(), (_) async {});
    runApp(const app.NotesApp());
    await binding.waitUntilFirstFrameRasterized.timeout(
      const Duration(seconds: 20),
    );
    log('first frame rasterized');
    await renderScene(scene);
    if (!failed) signal('READY $scene $token');
  } catch (error, stack) {
    fail(error, stack);
  }
}
