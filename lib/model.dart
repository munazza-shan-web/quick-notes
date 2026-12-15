import 'dart:convert';

const defaults = ['Personal', 'Work', 'Shopping', 'Ideas', 'Study', 'General'];

enum Folder { active, archived, deleted }

enum Order { modified, newest, oldest, alphabetical }

class Task {
  Task(this.text, [this.done = false]);
  String text;
  bool done;
  Map<String, dynamic> toJson() => {'text': text, 'done': done};
}

void require(bool ok) {
  if (!ok) throw const FormatException('Invalid backup');
}

class Entry {
  Entry(this.list);
  final bool list;
  String title = '', body = '', category = 'General';
  DateTime created = DateTime.now(), modified = DateTime.now();
  bool pin = false, star = false;
  int color = 0;
  Folder folder = Folder.active;
  final tasks = <Task>[];
  int get count => tasks.where((t) => t.done).length;
  String get name => title.trim().isEmpty
      ? (list ? 'Untitled checklist' : 'Untitled note')
      : title;
  String get content => list
      ? tasks.map((t) => '${t.done ? "[x]" : "[ ]"} ${t.text}').join('\n')
      : body;
  String get plain => '$name\n\n$content';
  Map<String, dynamic> toJson() => {
    'title': title,
    'body': body,
    'list': list,
    'category': category,
    'created': created.millisecondsSinceEpoch,
    'modified': modified.millisecondsSinceEpoch,
    'pin': pin,
    'star': star,
    'color': color,
    'folder': folder.name,
    'tasks': tasks.map((t) => t.toJson()).toList(),
  };
  factory Entry.read(Map m) {
    final e = Entry(m['list'])
      ..title = m['title']
      ..body = m['body']
      ..category = m['category']
      ..created = DateTime.fromMillisecondsSinceEpoch(m['created'])
      ..modified = DateTime.fromMillisecondsSinceEpoch(m['modified'])
      ..pin = m['pin']
      ..star = m['star']
      ..color = m['color']
      ..folder = Folder.values.byName(m['folder']);
    require(e.color >= 0 && e.color < 6);
    for (final t in m['tasks'] as List) {
      e.tasks.add(Task(t['text'], t['done']));
    }
    require(e.list ? e.body.isEmpty : e.tasks.isEmpty);
    return e;
  }
}

class Journal {
  List<String> categories = [...defaults];
  final entries = <Entry>[];
  bool dark = false, haptics = true, started = false;
  int font = 17;
  Order order = Order.modified;
  String encode() => jsonEncode({
    'format': 'quickNotes/1',
    'categories': categories,
    'entries': entries,
    'dark': dark,
    'haptics': haptics,
    'started': started,
    'font': font,
    'order': order.name,
  });
  static Journal decode(String raw) {
    final m = jsonDecode(raw) as Map;
    require(m['format'] == 'quickNotes/1');
    final j = Journal()
      ..categories = List<String>.from(m['categories'])
      ..dark = m['dark']
      ..haptics = m['haptics']
      ..started = m['started']
      ..font = m['font']
      ..order = Order.values.byName(m['order']);
    final cats = j.categories;
    require(
      j.font >= 14 &&
          j.font <= 24 &&
          defaults.every(cats.contains) &&
          cats.every((s) => s.trim() == s && s.isNotEmpty && s.length <= 100) &&
          cats.map((s) => s.toLowerCase()).toSet().length == cats.length,
    );
    for (final row in m['entries'] as List) {
      final e = Entry.read(row);
      require(cats.contains(e.category));
      j.entries.add(e);
    }
    return j;
  }

  void changeCategory(String old, String? replacement) {
    require(!defaults.contains(old) && categories.contains(old));
    if (replacement == null) {
      categories.remove(old);
    } else {
      categories[categories.indexOf(old)] = replacement;
    }
    for (final e in entries.where((e) => e.category == old)) {
      e.category = replacement ?? 'General';
    }
  }

  List<Entry> find(String page, String query, String? category) {
    final results = entries.where((e) {
      if (category != null && e.category != category) return false;
      if (page == 'Recently deleted') return e.folder == Folder.deleted;
      if (page == 'Archive') return e.folder == Folder.archived;
      if (e.folder == Folder.deleted ||
          (page != 'Search' && e.folder != Folder.active))
        return false;
      if (page == 'Notes' && e.list ||
          page == 'Checklists' && !e.list ||
          page == 'Favorites' && !e.star ||
          page == 'Pinned' && !e.pin)
        return false;
      return query.trim().isEmpty ||
          e.plain.toLowerCase().contains(query.trim().toLowerCase());
    }).toList();
    results.sort(
      (a, b) => a.pin != b.pin
          ? (a.pin ? -1 : 1)
          : switch (order) {
              Order.newest => b.created.compareTo(a.created),
              Order.oldest => a.created.compareTo(b.created),
              Order.alphabetical => a.name.toLowerCase().compareTo(
                b.name.toLowerCase(),
              ),
              Order.modified => b.modified.compareTo(a.modified),
            },
    );
    return results;
  }
}
