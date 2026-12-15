part of 'main.dart';

String stamp(BuildContext c, DateTime t) {
  final l = MaterialLocalizations.of(c);
  return '${l.formatMediumDate(t)} · ${l.formatTimeOfDay(TimeOfDay.fromDateTime(t))}';
}

IconData categoryIcon(String category) => switch (category) {
  'Personal' => Icons.person_outline,
  'Work' => Icons.work_outline,
  'Shopping' => Icons.shopping_bag_outlined,
  'Ideas' => Icons.lightbulb_outline,
  'Study' => Icons.school_outlined,
  'General' => Icons.folder_outlined,
  _ => Icons.label_outline,
};

class Library extends StatefulWidget {
  const Library(this.page, {this.category, super.key});
  final String page;
  final String? category;
  @override
  State<Library> createState() => _Library();
}

class _Library extends State<Library> {
  late String? category = widget.category;
  String query = '';
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (c, _) {
      final page = widget.page,
          home = page == 'Home',
          search = page == 'Search';
      final filter = book.categories.contains(category) ? category : null;
      final results = book.find(page, query, filter);
      void create(bool list) =>
          push(c, Editor(Entry(list)..category = filter ?? 'General'));
      return Scaffold(
        appBar: AppBar(
          title: Text(
            home ? 'Quick Notes' : page,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            if (!search)
              IconButton(
                tooltip: 'Search',
                onPressed: () => push(c, const Library('Search')),
                icon: const Icon(Icons.search),
              ),
            PopupMenuButton<String>(
              tooltip: 'Collections',
              onSelected: (s) =>
                  push(c, s == 'Categories' ? const Categories() : Library(s)),
              itemBuilder: (_) => [
                for (final f in folders.keys)
                  PopupMenuItem(value: f, child: Text(f)),
              ],
            ),
          ],
        ),
        floatingActionButton: page == 'Notes' || page == 'Checklists'
            ? FloatingActionButton.extended(
                onPressed: () => create(page == 'Checklists'),
                icon: const Icon(Icons.add),
                label: Text(page == 'Notes' ? 'New note' : 'New list'),
              )
            : null,
        body: SafeArea(
          child: pane(
            CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (search)
                          TextField(
                            autofocus: true,
                            onChanged: (s) => setState(() => query = s),
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.search),
                              hintText: 'Search including archive',
                            ),
                          ),
                        if (home) ...[
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(26),
                              gradient: const LinearGradient(
                                colors: [Color(0xff4438ac), Color(0xff7162e6)],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Capture something',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  children: [
                                    for (final list in [false, true])
                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: Colors.white,
                                          foregroundColor: const Color(
                                            0xff41349b,
                                          ),
                                        ),
                                        onPressed: () => create(list),
                                        icon: Icon(
                                          list
                                              ? Icons.checklist
                                              : Icons.edit_outlined,
                                        ),
                                        label: Text(
                                          list ? 'Checklist' : 'Note',
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final f in folders.keys)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ActionChip(
                                      avatar: Icon(folders[f]),
                                      label: Text(f),
                                      onPressed: () => push(
                                        c,
                                        f == 'Categories'
                                            ? const Categories()
                                            : Library(f),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          heading('Your library'),
                        ],
                        Wrap(
                          spacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            PopupMenuButton<String>(
                              onSelected: (v) => setState(
                                () => category = v.isEmpty ? null : v,
                              ),
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: '',
                                  child: Text('All categories'),
                                ),
                                for (final s in book.categories)
                                  PopupMenuItem(value: s, child: Text(s)),
                              ],
                              child: Chip(
                                avatar: const Icon(Icons.filter_list),
                                label: Text(
                                  filter ?? 'All categories',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            PopupMenuButton<Order>(
                              initialValue: book.order,
                              onSelected: (v) {
                                book.order = v;
                                store.save();
                              },
                              itemBuilder: (_) => [
                                for (final o in Order.values)
                                  PopupMenuItem(
                                    value: o,
                                    child: Text(sortName(o)),
                                  ),
                              ],
                              child: Chip(
                                avatar: const Icon(Icons.sort),
                                label: Text(sortName(book.order)),
                              ),
                            ),
                          ],
                        ),
                        if (results.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Column(
                              children: [
                                CircleAvatar(
                                  radius: 38,
                                  backgroundColor: colors.first.withValues(
                                    alpha: .14,
                                  ),
                                  child: Icon(
                                    search
                                        ? Icons.search_off
                                        : Icons.note_add_outlined,
                                    size: 38,
                                  ),
                                ),
                                heading(
                                  filter != null || search
                                      ? 'No matches'
                                      : 'Nothing here yet',
                                ),
                                Text(
                                  home
                                      ? 'Start with a note or a checklist.'
                                      : search
                                      ? 'Try another word or category.'
                                      : 'Items in this collection will appear here.',
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
                  sliver: SliverList.builder(
                    itemCount: results.length,
                    itemBuilder: (_, i) => EntryCard(results[i]),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

String sortName(Order o) =>
    const ['Last modified', 'Newest', 'Oldest', 'A–Z'][o.index];

class EntryCard extends StatelessWidget {
  const EntryCard(this.e, {super.key});
  final Entry e;
  @override
  Widget build(BuildContext c) {
    final deleted = e.folder == Folder.deleted;
    return Card(
      elevation: 0,
      color: Theme.of(c).colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: () => deleted ? recover(c, e) : push(c, Editor(e)),
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(width: 5, color: colors[e.color])),
          ),
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(categoryIcon(e.category), size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(e.category, overflow: TextOverflow.ellipsis),
                  ),
                  if (e.pin) const Icon(Icons.push_pin, size: 18),
                  if (!deleted)
                    IconButton(
                      tooltip: 'Favorite',
                      icon: Icon(
                        e.star ? Icons.star : Icons.star_outline,
                        color: e.star ? colors[2] : null,
                      ),
                      onPressed: () {
                        e.star = !e.star;
                        store.pulse();
                        store.save(e);
                      },
                    ),
                  actions(c, e, false),
                ],
              ),
              Text(
                e.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: book.font + 2.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (e.list)
                progress(e)
              else if (e.body.isNotEmpty)
                Text(
                  e.body,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: book.font.toDouble()),
                ),
              const SizedBox(height: 10),
              Text(
                '${e.folder == Folder.archived ? "Archived · " : ""}${stamp(c, e.modified)}',
                style: Theme.of(c).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget progress(Entry e) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 8),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LinearProgressIndicator(
        borderRadius: BorderRadius.circular(8),
        minHeight: 6,
        value: e.tasks.isEmpty ? 0 : e.count / e.tasks.length,
      ),
      const SizedBox(height: 6),
      Text('${e.count} completed · ${e.tasks.length - e.count} remaining'),
    ],
  ),
);
Future<void> recover(BuildContext c, Entry e) async {
  if (await confirm(c, 'Restore item?', e.name, 'Restore')) {
    e.folder = Folder.active;
    store.save(e);
  }
}

class Categories extends StatelessWidget {
  const Categories({super.key});
  Future<void> edit(BuildContext c, [String? old]) async {
    String value = old ?? '';
    final name = await showDialog<String>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(old == null ? 'New category' : 'Rename category'),
        content: TextFormField(
          initialValue: value,
          maxLength: 50,
          autofocus: true,
          onChanged: (s) => value = s,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, value.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name == old) return;
    if (name.isEmpty ||
        name.length > 100 ||
        book.categories.any(
          (s) => s != old && s.toLowerCase() == name.toLowerCase(),
        )) {
      toast('Use a unique, non-empty name.');
      return;
    }
    if (old == null) {
      book.categories.add(name);
    } else {
      book.changeCategory(old, name);
    }
    store.save();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(
      title: const Text('Categories'),
      actions: [
        IconButton(
          tooltip: 'New category',
          onPressed: () => edit(c),
          icon: const Icon(Icons.add),
        ),
      ],
    ),
    body: pane(
      ListenableBuilder(
        listenable: store,
        builder: (_, child) => ListView(
          children: [
            for (final s in book.categories)
              ListTile(
                leading: Icon(categoryIcon(s)),
                title: Text(s),
                onTap: () => push(c, Library('Search', category: s)),
                trailing: defaults.contains(s)
                    ? const Icon(Icons.chevron_right)
                    : PopupMenuButton<String>(
                        itemBuilder: (_) => [
                          for (final a in ['Rename', 'Delete'])
                            PopupMenuItem(value: a, child: Text(a)),
                        ],
                        onSelected: (a) async {
                          if (a == 'Rename') {
                            await edit(c, s);
                          } else if (await confirm(
                            c,
                            'Remove category?',
                            'Items will move to General.',
                            'Remove',
                          )) {
                            book.changeCategory(s, null);
                            store.save();
                          }
                        },
                      ),
              ),
          ],
        ),
      ),
    ),
  );
}
