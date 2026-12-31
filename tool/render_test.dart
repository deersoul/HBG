import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbg/journal.dart';
import 'package:hbg/main.dart';

class PreviewJournal extends Journal {
  late Uint8List sky;
  @override
  Future<Uint8List> bytes(String name) async => sky;
}

void main() {
  testWidgets('render HBG preview', (t) async {
    t.view.physicalSize = const Size(390, 820);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final key = GlobalKey();
    final book = PreviewJournal()
      ..plots = [
        1,
        0,
        5,
        1,
        4,
        4,
        2,
        11,
        0,
        6,
        1,
        0,
        3,
        7,
        10,
        9,
        7,
        0,
        6,
        0,
        6,
        12,
        8,
        0,
        9,
      ];
    for (int i = 0; i < 20; i++) {
      book.entries.add(
        Entry(
          (i + 1) % missions.length,
          DateTime.now().subtract(Duration(days: i + 1)),
          i == 0 ? '골목 끝에 작은 빵집을 발견했다.' : '',
          null,
        ),
      );
    }
    await t.runAsync(() async {
      for (final entry in {
        'Pretendard': [
          'Regular',
          'Medium',
          'SemiBold',
          'Bold',
        ].map((n) => 'assets/fonts/Pretendard-$n.otf'),

        'MaterialIcons': [
          'build/unit_test_assets/fonts/MaterialIcons-Regular.otf',
        ],
      }.entries) {
        final loader = FontLoader(entry.key);
        for (final font in entry.value) {
          loader.addFont(
            File(font).readAsBytes().then((b) => b.buffer.asByteData()),
          );
        }
        await loader.load();
      }
      for (final name in [
        "haebom",
        "developer-deer",
        "street",
        "isle",
        "gift",
        "icon",
        "pines",
        "tent",
        "fire",
        "woodland",
      ]) {
        final data = await File('assets/$name.png').readAsBytes();
        final codec = await ui.instantiateImageCodec(data);
        final frame = await codec.getNextFrame();
        final k = AssetBundleImageKey(
          bundle: rootBundle,
          name: 'assets/$name.png',
          scale: 1,
        );
        PaintingBinding.instance.imageCache.putIfAbsent(
          k,
          () => OneFrameImageStreamCompleter(
            Future.value(ImageInfo(image: frame.image)),
          ),
        );
      }
    });
    await t.pumpWidget(RepaintBoundary(key: key, child: Haebolka(book)));
    Future<void> save(String name) async {
      await t.pump();
      await t.pump(const Duration(milliseconds: 150));
      final area =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await area.toImage(pixelRatio: 2);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        await File('build/$name.png').writeAsBytes(data!.buffer.asUint8List());
        img.dispose();
      });
    }

    Future<void> tap(String text) async {
      final f = find.text(text);
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await save('01-intro');
    await t.pump(const Duration(seconds: 3));
    await save('02-home');
    await t.tap(find.byTooltip('설정'));
    await t.pumpAndSettle();
    await tap('개발자 정보');
    await save('developer-info');
    await tap('닫기');
    Navigator.of(t.element(find.text('개발자 정보'))).pop();
    await t.pumpAndSettle();
    await tap('나의 숲');
    await t.tap(find.text('조명'));
    await t.pumpAndSettle();
    await save('04-forest');
    await t.tap(find.byTooltip('밤으로 보기'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('숲 감상하기'));
    await t.pumpAndSettle();
    await save('04-forest-night');
    await tap('챌린지');
    await tap('오늘의 하늘 한 컷');
    await save('03-mission');
    await tap('도전해볼까?');
    await tap('완료하고 기록 남기기');
    await t.enterText(
      find.byType(TextField),
      '퇴근길에 올려다본 하늘이 복숭아빛이었다.\n내일은 같은 자리에서 한 장 더 찍어 봐야지.',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await save('05-review');
    book.entries.insert(
      0,
      Entry(
        0,
        DateTime.now(),
        '퇴근길에 올려다본 하늘이 복숭아빛이었다.\n내일은 같은 자리에서 한 장 더 찍어 봐야지.',
        'sky.png',
      ),
    );
    await t.runAsync(() async {
      final data = await File('design/sky.png').readAsBytes();
      book.sky = data;
      final codec = await ui.instantiateImageCodec(data, targetWidth: 1080);
      final frame = await codec.getNextFrame();
      final provider = ResizeImage(MemoryImage(data), width: 1080);
      final k = await provider.obtainKey(ImageConfiguration.empty);
      PaintingBinding.instance.imageCache.putIfAbsent(
        k,
        () => OneFrameImageStreamCompleter(
          Future.value(ImageInfo(image: frame.image)),
        ),
      );
    });
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpWidget(RepaintBoundary(key: key, child: Haebolka(book)));
    await t.pump(const Duration(seconds: 3));
    await tap('도전 기록');
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    await save('06-history');
  });
}
