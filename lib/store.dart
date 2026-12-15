import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'browser_storage.dart' if (dart.library.io) 'android_storage.dart';
import "model.dart";
export "model.dart";

class Store extends ChangeNotifier {
  Store(this.data, this.write, {this.preview = false});
  final bool preview;
  Journal data;
  final Future<void> Function(String) write;
  static Future<Store> open() => openStore();

  bool failed = false;
  Future<void> pending = Future.value();
  int revision = 0;
  void save([Entry? e]) {
    if (e != null) {
      e.modified = DateTime.now();
      if (!data.entries.contains(e)) data.entries.add(e);
    }
    revision++;
    notifyListeners();
    if (!_saving) {
      pending = _flush();
    }
  }

  bool _saving = false;
  Future<void> _flush() async {
    _saving = true;
    while (true) {
      final current = revision;
      try {
        await write(data.encode());
        failed = false;
      } catch (_) {
        failed = true;
      }
      if (current == revision) break;
    }
    _saving = false;
    notifyListeners();
  }

  Future<bool> restore(Journal next) async {
    await pending;
    try {
      await write(next.encode());
    } catch (_) {
      return false;
    }
    data = next;
    failed = false;
    notifyListeners();
    return true;
  }

  void pulse() {
    if (data.haptics) HapticFeedback.selectionClick();
  }
}
