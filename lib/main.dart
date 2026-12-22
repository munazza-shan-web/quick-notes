import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'store.dart';
import 'ads.dart' as ads;
part 'library.dart';
part 'editor.dart';
part 'settings.dart';

const brand = 'Notezy',
    storeName = '$brand: Quick Notes',
    author = 'Center for Design Institute',
    version = '1.0.0';
const pages = ['Home', 'Notes', 'Checklists', 'Settings'];
const icons = [
  Icons.space_dashboard_outlined,
  Icons.description_outlined,
  Icons.checklist_rounded,
  Icons.tune,
];
const folders = {
  'Favorites': Icons.star_outline,
  'Pinned': Icons.push_pin_outlined,
  'Categories': Icons.category_outlined,
  'Archive': Icons.inventory_2_outlined,
  'Recently deleted': Icons.delete_outline,
};
const colors = [
  Color(0xff8175ee),
  Color(0xff39b99a),
  Color(0xffedaf47),
  Color(0xffec7693),
  Color(0xff569ce8),
  Color(0xff9ba2b1),
];
late Store store;
Journal get book => store.data;
final messages = GlobalKey<ScaffoldMessengerState>();
void toast(String text) {
  messages.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<void> push(BuildContext c, Widget w) async {
  await Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => w));
}

Future<bool> confirm(
  BuildContext c,
  String title,
  String message,
  String action,
) async =>
    await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
Widget logo([double size = 84]) => ClipRRect(
  borderRadius: BorderRadius.circular(size * .24),
  child: Image.asset('assets/logo.png', width: size, height: size),
);
Widget heading(String s) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 14),
  child: Text(
    s,
    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
  ),
);
Widget pane(Widget w) => Align(
  alignment: Alignment.topCenter,
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 780),
    child: w,
  ),
);
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Boot());
}

class Boot extends StatefulWidget {
  const Boot({super.key});
  @override
  State<Boot> createState() => _Boot();
}

class _Boot extends State<Boot> {
  late Future<Store> opening = load();
  Future<Store> load() async {
    final model = await Store.open();
    await Future<void>.delayed(const Duration(milliseconds: 450));
    return model;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Store>(
    future: opening,
    builder: (c, s) {
      if (s.hasData) {
        store = s.data!;
        return const NotesApp();
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xff4f42c1),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                logo(108),
                const Text(
                  brand,
                  style: TextStyle(color: Colors.white, fontSize: 21),
                ),
                if (s.hasError && kIsWeb) ...[
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Chrome preview • ${s.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => setState(() {
                      opening = Future.value(
                        Store(
                          Journal()..started = true,
                          (_) async {},
                          preview: true,
                        ),
                      );
                    }),
                    child: const Text('Preview without saving'),
                  ),
                ],
                if (s.hasError)
                  ElevatedButton(
                    onPressed: () => setState(() {
                      opening = load();
                    }),
                    child: const Text('Cannot open local data. Retry'),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class NotesApp extends StatelessWidget {
  const NotesApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (c, _) {
      final scheme =
          ColorScheme.fromSeed(
            seedColor: colors.first,
            brightness: book.dark ? Brightness.dark : Brightness.light,
          ).copyWith(
            primary: book.dark
                ? const Color(0xffc3baff)
                : const Color(0xff5245c7),
            surface: book.dark ? const Color(0xff202030) : Colors.white,
          );
      return MaterialApp(
        title: brand,
        scaffoldMessengerKey: messages,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: scheme,
          scaffoldBackgroundColor: book.dark
              ? const Color(0xff141420)
              : const Color(0xfff6f7fb),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent,
            scrolledUnderElevation: 0,
            centerTitle: false,
            titleTextStyle: null,
          ),
        ),
        builder: (c, w) => Column(
          children: [
            if (store.preview)
              const Material(
                color: Color(0xffffe6a2),
                child: SafeArea(
                  bottom: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: Text(
                        'Temporary preview · Changes disappear on refresh. Export to keep them.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black),
                      ),
                    ),
                  ),
                ),
              ),
            if (store.failed)
              Material(
                child: SafeArea(
                  bottom: false,
                  child: ListTile(
                    title: const Text('Changes unsaved. Check device storage.'),
                    trailing: TextButton(
                      onPressed: () => store.save(),
                      child: const Text('Retry'),
                    ),
                  ),
                ),
              ),
            Expanded(child: w!),
          ],
        ),
        home: book.started ? const Shell() : const Welcome(),
      );
    },
  );
}

class Welcome extends StatelessWidget {
  const Welcome({super.key});
  @override
  Widget build(BuildContext context) {
    void finish() {
      book.started = true;
      store.save();
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                logo(112),
                const SizedBox(height: 30),
                Text(
                  'A little space for\nbig ideas.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Capture a thought or tick off a list in $brand. Everything stays on this device until you share it. Make a backup in Settings before switching phones.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: finish,
                  child: const Text('Get started'),
                ),
                TextButton(onPressed: finish, child: const Text('Skip')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _Shell();
}

class _Shell extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      labelBehavior: MediaQuery.sizeOf(context).width < 370
          ? NavigationDestinationLabelBehavior.onlyShowSelected
          : NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (i) {
        if (busy) return;
        store.pulse();
        setState(() => tab = i);
      },
      destinations: [
        for (int i = 0; i < 4; i++)
          NavigationDestination(icon: Icon(icons[i]), label: pages[i]),
      ],
    ),
    body: tab == 3 ? const Settings() : Library(pages[tab], key: ValueKey(tab)),
  );
}
