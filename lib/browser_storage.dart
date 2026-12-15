import 'package:web/web.dart' as web;
import 'store.dart';

Future<Store> openStore() async {
  const key = 'quicknotes.journal.v1';
  late final web.Storage storage;
  String? saved;
  try {
    storage = web.window.localStorage;
    saved = storage.getItem(key);
    final probe = '$key.probe.${DateTime.now().microsecondsSinceEpoch}';
    storage.setItem(probe, '1');
    storage.removeItem(probe);
  } catch (_) {
    throw StateError(
      'Chrome storage is blocked or full. Check site data permissions and available space.',
    );
  }
  late final Journal data;
  try {
    data = saved == null ? Journal() : Journal.decode(saved);
  } catch (_) {
    throw const FormatException(
      'Saved data could not be read. The original remains untouched.',
    );
  }
  return Store(data, (value) async {
    storage.setItem(key, value);
  });
}
