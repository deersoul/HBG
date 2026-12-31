import 'dart:io';
import 'package:flutter/services.dart';

// Let the widget-test clock finish loading local text before settling frames.
class PreviewAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (key == 'assets/letters.txt') return File(key).readAsStringSync();
    return rootBundle.loadString(key, cache: cache);
  }
}
