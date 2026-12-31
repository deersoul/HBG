import 'dart:typed_data';
import 'dart:convert';
import 'package:idb_shim/idb_browser.dart';

const store = 'entries';
final db = idbFactoryBrowser.open(
  'hbg-v1',
  version: 1,
  onUpgradeNeeded: (e) => e.database.createObjectStore(store),
);
Future<String?> _read(String key) async {
  final tx = (await db).transaction(store, idbModeReadOnly);
  final result = await tx.objectStore(store).getObject(key);
  await tx.completed;
  return result as String?;
}

Future<void> _set(String key, String? value) async {
  final tx = (await db).transaction(store, idbModeReadWrite);
  final s = tx.objectStore(store);
  if (value == null) {
    await s.delete(key);
  } else {
    await s.put(value, key);
  }
  await tx.completed;
}

Future<String?> read() => _read('journal');
Future<void> write(String value) => _set('journal', value);
Future<Uint8List> photo(String name) async =>
    base64Decode((await _read(name))!);
Future<void> put(String name, Uint8List bytes) =>
    _set(name, base64Encode(bytes));
Future<void> remove(String name) => _set(name, null);
