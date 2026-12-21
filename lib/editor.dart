part of 'main.dart';

Future<bool> exportFile(String name, String text) async {
  final path = await FilePicker.platform.saveFile(
    fileName: name,
    bytes: Uint8List.fromList(utf8.encode(text)),
  );
  if (path != null) toast('File saved');
  return path != null;
}

Widget actions(BuildContext c, Entry e, bool editor) => PopupMenuButton<String>(
  tooltip: 'Item options',
  itemBuilder: (_) => [
    for (final label
        in e.folder == Folder.deleted
            ? ['Restore', 'Delete permanently']
            : [
                e.pin ? 'Unpin' : 'Pin',
                e.star ? 'Remove favorite' : 'Favorite',
                e.folder == Folder.archived ? 'Restore' : 'Archive',
                'Duplicate',
                'Copy',
                'Share',
                'Export text',
                'Delete',
              ])
      PopupMenuItem(value: label, child: Text(label)),
  ],
  onSelected: (label) async {
    store.pulse();
    try {
      switch (label) {
        case 'Copy':
          await Clipboard.setData(ClipboardData(text: e.plain));
          toast('Copied');
          return;
        case 'Share':
          // iPad presents the share sheet as an anchored popover.
          final box = c.findRenderObject() as RenderBox?;
          await SharePlus.instance.share(
            ShareParams(
              text: e.plain,
              subject: e.name,
              sharePositionOrigin: box == null
                  ? null
                  : box.localToGlobal(Offset.zero) & box.size,
            ),
          );
          return;
        case 'Export text':
          await exportFile(
            'note-${DateTime.now().millisecondsSinceEpoch}.txt',
            e.plain,
          );
          return;
        case 'Duplicate':
          final copy = Entry.read(e.toJson())
            ..title = '${e.name} (copy)'
            ..created = DateTime.now()
            ..folder = Folder.active;
          store.save(copy);
          toast('Copy added to Home');
          return;
        case 'Delete permanently':
          if (await confirm(
            c,
            'Delete forever?',
            'This cannot be undone.',
            'Delete forever',
          )) {
            book.entries.remove(e);
            store.save();
          }
          return;
        case 'Delete':
          if (!await confirm(c, 'Move to Recently deleted?', e.name, 'Delete'))
            return;
          e.folder = Folder.deleted;
          break;
        case 'Archive':
          e.folder = Folder.archived;
          break;
        case 'Restore':
          e.folder = Folder.active;
          break;
        case 'Pin':
        case 'Unpin':
          e.pin = !e.pin;
          break;
        default:
          e.star = !e.star;
      }
      store.save(e);
      if (editor &&
          ['Delete', 'Archive', 'Restore'].contains(label) &&
          c.mounted)
        Navigator.pop(c);
    } catch (_) {
      toast('Could not finish that action. Check the selected app or storage.');
    }
  },
);

class Editor extends StatefulWidget {
  const Editor(this.entry, {super.key});
  final Entry entry;
  @override
  State<Editor> createState() => _Editor();
}

class _Editor extends State<Editor> {
  Entry get e => widget.entry;
  Task? focus;
  void change() {
    store.save(e);
    setState(() {});
  }

  void add() {
    focus = Task('');
    e.tasks.add(focus!);
    change();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients)
        scroll.jumpTo(scroll.position.maxScrollExtent);
    });
  }

  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final style = TextStyle(fontSize: book.font.toDouble(), height: 1.5);
    return Scaffold(
      appBar: AppBar(
        title: Text(e.list ? 'Checklist' : 'Note'),
        actions: [
          IconButton(
            tooltip: e.pin ? 'Unpin' : 'Pin',
            onPressed: () {
              e.pin = !e.pin;
              store.pulse();
              change();
            },
            icon: Icon(e.pin ? Icons.push_pin : Icons.push_pin_outlined),
          ),
          IconButton(
            tooltip: 'Favorite',
            onPressed: () {
              e.star = !e.star;
              change();
            },
            icon: Icon(e.star ? Icons.star : Icons.star_outline),
          ),
          actions(c, e, true),
        ],
      ),
      body: SafeArea(
        child: pane(
          CustomScrollView(
            controller: scroll,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        initialValue: e.title,
                        autofocus: !book.entries.contains(e),
                        maxLines: null,
                        textInputAction: TextInputAction.next,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Title',
                          border: InputBorder.none,
                        ),
                        onChanged: (v) {
                          e.title = v;
                          change();
                        },
                      ),
                      Text(
                        'Created ${stamp(c, e.created)}\nUpdated ${stamp(c, e.modified)}',
                        style: Theme.of(c).textTheme.bodySmall,
                      ),
                      DropdownButton<String>(
                        isExpanded: true,
                        value: e.category,
                        items: [
                          for (final s in book.categories)
                            DropdownMenuItem(
                              value: s,
                              child: Text(s, overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (s) {
                          if (s != null) {
                            e.category = s;
                            change();
                          }
                        },
                      ),
                      Wrap(
                        children: [
                          for (int i = 0; i < colors.length; i++)
                            IconButton(
                              tooltip: const [
                                'Iris',
                                'Mint',
                                'Honey',
                                'Rose',
                                'Sky',
                                'Slate',
                              ][i],
                              onPressed: () {
                                e.color = i;
                                change();
                              },
                              icon: CircleAvatar(
                                radius: 15,
                                backgroundColor: colors[i],
                                child: e.color == i
                                    ? const Icon(
                                        Icons.check,
                                        color: Colors.black,
                                        size: 18,
                                      )
                                    : null,
                              ),
                            ),
                        ],
                      ),
                      if (e.list)
                        progress(e)
                      else
                        TextFormField(
                          initialValue: e.body,
                          minLines: 10,
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                          style: style,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Write a note…',
                          ),
                          onChanged: (v) {
                            e.body = v;
                            change();
                          },
                        ),
                    ],
                  ),
                ),
              ),
              if (e.list) ...[
                SliverReorderableList(
                  itemCount: e.tasks.length,
                  onReorderItem: (from, to) {
                    e.tasks.insert(to, e.tasks.removeAt(from));
                    store.pulse();
                    change();
                  },
                  itemBuilder: (c, i) {
                    final t = e.tasks[i];
                    return Material(
                      key: ObjectKey(t),
                      color: Theme.of(c).colorScheme.surface,
                      child: Row(
                        children: [
                          Checkbox(
                            value: t.done,
                            onChanged: (v) {
                              t.done = v!;
                              store.pulse();
                              change();
                            },
                          ),
                          Expanded(
                            child: TextFormField(
                              initialValue: t.text,
                              autofocus: t == focus,
                              maxLines: null,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => add(),
                              style: style.copyWith(
                                decoration: t.done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'List item',
                                border: InputBorder.none,
                              ),
                              onChanged: (v) {
                                t.text = v;
                                change();
                              },
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove item',
                            icon: const Icon(Icons.close),
                            onPressed: () async {
                              if (await confirm(
                                    c,
                                    'Remove item?',
                                    t.text,
                                    'Remove',
                                  ) &&
                                  mounted) {
                                e.tasks.remove(t);
                                change();
                              }
                            },
                          ),
                          ReorderableDragStartListener(
                            index: i,
                            child: const Padding(
                              padding: EdgeInsets.all(12),
                              child: Icon(Icons.drag_handle),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      spacing: 12,
                      children: [
                        FilledButton.icon(
                          onPressed: add,
                          icon: const Icon(Icons.add),
                          label: const Text('Add item'),
                        ),
                        if (e.count > 0)
                          TextButton(
                            onPressed: () async {
                              if (await confirm(
                                    c,
                                    'Clear completed items?',
                                    'This removes ${e.count} items permanently.',
                                    'Clear',
                                  ) &&
                                  mounted) {
                                e.tasks.removeWhere((t) => t.done);
                                change();
                              }
                            },
                            child: const Text('Clear completed'),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
