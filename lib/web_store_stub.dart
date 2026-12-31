import 'dart:typed_data';

Future<String?> read() => throw UnsupportedError('web');
Future<void> write(String value) => throw UnsupportedError('web');
Future<Uint8List> photo(String name) => throw UnsupportedError('web');
Future<void> put(String name, Uint8List bytes) => throw UnsupportedError('web');
Future<void> remove(String name) => throw UnsupportedError('web');
