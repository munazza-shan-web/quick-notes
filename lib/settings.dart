part of 'main.dart';

bool busy = false;

const information = [
  'About $brand',
  'Privacy Policy (offline)',
  'Terms of Use (offline)',
  'Contact us',
];
Widget link(
  BuildContext c,
  String label,
  IconData icon,
  VoidCallback callback,
) => ListTile(
  leading: Icon(icon),
  title: Text(label),
  trailing: const Icon(Icons.chevron_right),
  onTap: callback,
);

class Settings extends StatefulWidget {
  const Settings({super.key});
  @override
  State<Settings> createState() => _Settings();
}

class _Settings extends State<Settings> {
  Future<void> transfer(bool importing) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (!importing) {
        if (await exportFile(
              'notezy-${DateTime.now().millisecondsSinceEpoch}.json',
              book.encode(),
            ) &&
            mounted)
          ads.backupFinished();
        return;
      }
      final picked = await FilePicker.platform.pickFiles(withData: true);
      if (picked == null) return;
      final incoming = Journal.decode(utf8.decode(picked.files.single.bytes!));
      if (!mounted ||
          !await confirm(
            context,
            'Replace all local data?',
            'Restore ${incoming.entries.length} items, categories and preferences? This replaces your current library including deleted items.',
            'Replace',
          ))
        return;
      incoming.started = true;
      final saved = await store.restore(incoming);
      toast(
        saved ? 'Backup restored' : 'Restore failed. Current library retained.',
      );
    } catch (_) {
      toast(
        importing
            ? 'Cannot read a valid $brand backup. No changes made.'
            : 'Backup failed. Check available storage.',
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: pane(
          ListenableBuilder(
            listenable: store,
            builder: (_, child) => ListView(
              padding: const EdgeInsets.all(16),
              children: [
                heading('Preferences'),
                SwitchListTile(
                  title: const Text('Dark mode'),
                  value: book.dark,
                  onChanged: (v) {
                    book.dark = v;
                    store.save();
                  },
                ),
                SwitchListTile(
                  title: const Text('Haptic feedback'),
                  value: book.haptics,
                  onChanged: (v) {
                    book.haptics = v;
                    store.pulse();
                    store.save();
                  },
                ),
                ListTile(
                  title: Text(
                    'Note text · ${book.font}',
                    style: TextStyle(fontSize: book.font.toDouble()),
                  ),
                  subtitle: Slider(
                    min: 14,
                    max: 24,
                    divisions: 10,
                    value: book.font.toDouble(),
                    onChanged: (v) {
                      book.font = v.round();
                      store.save();
                    },
                  ),
                ),
                heading('Local data'),
                const Text(
                  'Backups include archived and deleted items. Files are unencrypted. Choose a private location.',
                ),
                if (busy) const LinearProgressIndicator(),
                link(
                  c,
                  'Save JSON backup',
                  Icons.download_outlined,
                  () => transfer(false),
                ),
                link(c, 'Restore backup', Icons.restore, () => transfer(true)),
                link(
                  c,
                  'Categories',
                  Icons.category_outlined,
                  () => push(c, const Categories()),
                ),
                heading('Help & information'),
                for (final s in information)
                  link(c, s, Icons.info_outline, () => push(c, Info(s))),
                ads.privacy(),
                const SizedBox(height: 40),
                ads.banner(),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

const officialPages = {
  'Privacy Policy': 'https://appsubmit.io/a/quicknotesbyus/privacy',
  'Terms of Use': 'https://appsubmit.io/a/quicknotesbyus/terms',
  'Support': 'https://appsubmit.io/a/quicknotesbyus/support',
};

Future<void> openOfficialPage(BuildContext context, String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
      return;
    }
  } catch (_) {
    // Keep the address accessible when a browser is unavailable.
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Could not open the browser'),
      content: SelectableText(url),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

class Info extends StatelessWidget {
  const Info(this.page, {super.key});
  final String page;
  @override
  Widget build(BuildContext c) {
    final about = page == information.first, contact = page == information.last;
    return Scaffold(
      appBar: AppBar(title: Text(page)),
      body: SafeArea(
        child: pane(
          ListView(
            padding: const EdgeInsets.all(22),
            children: [
              Center(child: logo()),
              heading(brand),
              if (about || contact) ...[
                const Text('App Store: $storeName'),
                const Text('Version $version · $author'),
                if (about) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'Keep thoughts and tasks together. Use categories to separate projects, pin what matters today, and take your library with you using a local backup.',
                  ),
                  for (final entry in officialPages.entries)
                    ListTile(
                      leading: const Icon(Icons.open_in_new),
                      title: Text(entry.key),
                      subtitle: const Text('Opens in your browser'),
                      onTap: () => openOfficialPage(c, entry.value),
                    ),
                  for (final s in information.skip(1))
                    link(c, s, Icons.arrow_outward, () => push(c, Info(s))),
                ] else ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Send a support request or feedback through our website. Include your email for a reply.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () =>
                        openOfficialPage(c, officialPages['Support']!),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Contact support'),
                  ),
                  OutlinedButton(
                    onPressed: () =>
                        openOfficialPage(c, officialPages['Support']!),
                    child: const Text('Send feedback'),
                  ),
                ],
              ] else
                FutureBuilder<String>(
                  future: rootBundle.loadString(
                    page == information[1]
                        ? 'assets/privacy.txt'
                        : 'assets/terms.txt',
                  ),
                  builder: (_, s) => s.hasData
                      ? SelectableText(
                          s.data!,
                          style: const TextStyle(fontSize: 16, height: 1.55),
                        )
                      : s.hasError
                      ? const Text('Unable to load document')
                      : const LinearProgressIndicator(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
