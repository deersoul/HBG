import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbg/journal.dart';
import 'package:hbg/main.dart';
import 'preview_assets.dart';

// Run with --dart-define=PLAY_SHOTS=true to lay out each store surface
// at its own viewport. All captures use production widgets and sample data.
const playShots = bool.fromEnvironment('PLAY_SHOTS');
const phone = Size(468, 832);
const tablet7 = Size(612, 1088);
const square = Size(840, 840);
const landscape = Size(960, 720);
const cover = Size(520, 832);
const shots = {
  '02-home': ('01-home', '01-home-1x1', square),
  '03-mission': ('02-mission', '03-mission-10x16', cover),
  '04-forest': ('03-forest', '04-forest-1x1', square),
  '06-history': ('04-journal', '02-journal-4x3', landscape),
  '05-review': ('05-review', '06-review-10x16', cover),
  'library': ('06-library', '05-library-4x3', landscape),
  '04-forest-night': ('07-night', '07-night-10x16', cover),
  'badges': ('08-badges', '08-badges-1x1', square),
};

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
    final bundle = PreviewAssets();
    const channel = MethodChannel('hbg/letters');
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => {});
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final book = PreviewJournal()
      ..favorites = {0, 3, 5, 8}
      ..plots = [
        19,
        15,
        10,
        14,
        1,
        4,
        13,
        28,
        0,
        20,
        18,
        17,
        25,
        26,
        16,
        24,
        0,
        22,
        0,
        27,
        21,
        6,
        12,
        23,
        13,
      ];
    for (int i = 0; i < 34; i++) {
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
        "forest-classics",
        "forest-sketches",
      ]) {
        final data = await File('assets/$name.png').readAsBytes();
        final codec = await ui.instantiateImageCodec(data);
        final frame = await codec.getNextFrame();
        final k = AssetBundleImageKey(
          bundle: bundle,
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
    Widget preview() => RepaintBoundary(
      key: key,
      child: DefaultAssetBundle(bundle: bundle, child: Haebolka(book)),
    );
    await t.pumpWidget(preview());
    Future<void> capture(String path, double scale) async {
      await t.pump();
      await t.pump(const Duration(milliseconds: 150));
      final area =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await area.toImage(pixelRatio: scale);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        final file = File('$path.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
        img.dispose();
      });
    }

    Future<void> save(String name) async {
      if (!playShots) return capture('build/$name', 2);
      final shot = shots[name];
      if (shot == null) return;
      for (final (folder, file, size, scale) in [
        ('phone', shot.$1, phone, 1080 / phone.width),
        ('foldable', shot.$2, shot.$3, shot.$3 == cover ? 2.5 : 2.0),
        ('tablet-7', shot.$1, tablet7, 2.0),
      ]) {
        t.view.physicalSize = size;
        await t.pumpAndSettle();
        await capture('build/play/$folder/$file', scale);
        await capture('build/thumbs/$folder/$file', 310 / size.width);
      }
      t.view.physicalSize = phone;
      await t.pumpAndSettle();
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
    if (!playShots) {
      await tap('오늘은 쉬어가기');
      await save('rest');
      await t.tap(find.byTooltip('돌아가기'));
      await t.pumpAndSettle();
      await tap('해봄이의 우체통');
      await t.pumpAndSettle();
      await save('mailbox');
      await tap('지난 편지');
      await save('past-letters');
      await t.tap(find.byTooltip('돌아가기'));
      await t.pumpAndSettle();
    }
    await t.tap(find.byTooltip('설정'));
    await t.pumpAndSettle();
    await tap('개발자 정보');
    await save('developer-info');
    await tap('닫기');
    Navigator.of(t.element(find.text('개발자 정보'))).pop();
    await t.pumpAndSettle();
    await tap('나의 숲');
    if (!playShots) {
      final savedPlots = book.plots;
      book.plots = [
        1,
        5,
        11,
        28,
        13,
        4,
        6,
        7,
        25,
        6,
        2,
        21,
        3,
        26,
        8,
        10,
        17,
        0,
        0,
        23,
        9,
        22,
        12,
        0,
        13,
      ];
      await tap('나무·꽃');
      await save('classic-trees');
      await capture('build/classic-preview', 1);
      await tap('캠핑·소품');
      await save('classic-camp');
      await tap('조명');
      await t.tap(find.byTooltip('밤으로 보기'));
      await t.pumpAndSettle();
      await save('classic-lights');
      await capture('build/classic-night', 1);
      await t.tap(find.byTooltip('낮으로 보기'));
      await t.pumpAndSettle();
      book.plots = savedPlots;
    }
    await tap('동물');
    await save('04-forest');
    if (!playShots) {
      final originalSize = t.view.physicalSize;
      t.view.physicalSize = const Size(390, 970);
      await t.pumpAndSettle();
      await capture('build/forest-preview', 1);
      await save('animals');
      t.view.physicalSize = originalSize;
      await t.pumpAndSettle();
      await tap('정원');
      await save('garden');
      await tap('피크닉');
      await save('picnic');
    }
    await t.tap(find.byTooltip('밤으로 보기'));
    await t.pumpAndSettle();
    if (!playShots) {
      await t.tap(find.byTooltip('숲 감상하기'));
      await t.pumpAndSettle();
    }
    await save('04-forest-night');
    await tap('챌린지');
    if (playShots) await save('library');
    await tap('오늘의 하늘 한 컷');
    await save('03-mission');
    await tap('도전해볼까?');
    await tap('미션 마무리하기');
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
    await t.pumpWidget(preview());
    await t.pump(const Duration(seconds: 3));
    await tap('도전 기록');
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    await save('06-history');
    if (playShots) {
      await tap('업적');
      await save('badges');
    }
  });
}
