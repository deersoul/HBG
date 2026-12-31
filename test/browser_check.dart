@TestOn('browser')
library;

import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbg/journal.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  test(
    'IndexedDB round trip including photo, toggles, active mission, points and decoration',
    () async {
      final first = Journal.browser();
      final bytes = Uint8List.fromList(List.generate(250000, (i) => i % 256));
      await first.start(0);
      first.music = false;
      await first.favorite(1);
      final middle = Journal.browser();
      await middle.load();
      expect(middle.music, isFalse);
      expect(middle.favorites, contains(1));
      expect(middle.active, 0);
      await middle.finish(
        '웹 후기',
        XFile.fromData(bytes, mimeType: 'image/png', name: 'test.png'),
      );
      await middle.decorate(2, 1);
      final last = Journal.browser();
      await last.load();
      expect(last.entries.single.review, '웹 후기');
      expect(last.active, isNull);
      expect(last.plots[2], 1);
      expect(last.balance, 0);
      expect(
        await last.bytes(last.entries.single.photo!),
        orderedEquals(bytes),
      );
    },
  );
}
