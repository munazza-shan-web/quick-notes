import 'package:sqflite/sqflite.dart';
import 'store.dart';

Future<Store> openStore() async {
  final db = await openDatabase(
    'quick_notes.db',
    version: 1,
    onCreate: (db, v) => db.execute(
      'CREATE TABLE journal(id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
    ),
  );
  final rows = await db.query('journal');
  return Store(
    rows.isEmpty ? Journal() : Journal.decode(rows.single['value'] as String),
    (value) async {
      await db.insert('journal', {
        'id': 1,
        'value': value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    },
  );
}
