import '../lib/model.dart';
import 'dart:convert';

void check(bool ok, String label) {
  if (!ok) throw StateError(label);
  print('PASS $label');
}

void main() {
  final j = Journal()
    ..categories.add('Project')
    ..started = true
    ..dark = true
    ..font = 21;
  final a = Entry(false)
    ..title = 'Plan'
    ..body = 'Ocean'
    ..category = 'Project'
    ..pin = true
    ..star = true;
  final b = Entry(true)
    ..title = 'Books'
    ..tasks.addAll([Task('Blue', true), Task('Green')]);
  j.entries.addAll([b, a]);
  check(j.find('Home', '', null).first == a, 'pin priority');
  check(j.find('Search', 'BLUE', null).single == b, 'task search');
  check(j.find('Search', 'oCeAn', 'Project').single == a, 'body and category');
  check(j.find('Favorites', '', null).single == a, 'favorite');
  check(
    j.find('Notes', '', null).single == a &&
        j.find('Checklists', '', null).single == b,
    'type filters',
  );
  check(b.count == 1, 'progress');
  b.tasks.first.done = false;
  check(b.count == 0, 'uncheck');
  a.folder = Folder.archived;
  check(
    j.find('Archive', '', null).single == a &&
        j.find('Home', '', null).single == b,
    'archive',
  );
  a.folder = Folder.deleted;
  check(
    j.find('Recently deleted', '', null).single == a &&
        j.find('Search', 'ocean', null).isEmpty,
    'trash',
  );
  j.changeCategory('Project', 'Studio');
  check(a.category == 'Studio', 'rename in trash');
  j.changeCategory('Studio', null);
  check(a.category == 'General', 'category fallback');
  a.folder = Folder.active;
  a.pin = false;
  j.order = Order.alphabetical;
  check(j.find('Home', '', null).first == b, 'restore and sort');
  final raw = j.encode();
  check(Journal.decode(raw).encode() == raw, 'full JSON round trip');
  for (final key in ['format', 'categories', 'entries', 'font', 'order']) {
    final bad = jsonDecode(raw) as Map;
    bad.remove(key);
    bool rejected = false;
    try {
      Journal.decode(jsonEncode(bad));
    } catch (_) {
      rejected = true;
    }
    check(rejected, 'reject missing $key');
  }
}
