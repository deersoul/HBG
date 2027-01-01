import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbg/forest.dart';
import 'package:hbg/forest_items.dart';
import 'package:hbg/journal.dart';

void main() {
  test(
    'old plot IDs and prices remain stable, every item is available once',
    () {
      expect(Journal.prices.take(13), [
        0,
        5,
        10,
        15,
        12,
        10,
        5,
        8,
        15,
        5,
        10,
        12,
        5,
      ]);
      expect(
        forestGroups.expand((group) => group.$2),
        unorderedEquals(List.generate(28, (i) => i + 1)),
      );
      expect(forestItems, hasLength(29));
      expect(
        forestItems.where((e) => e.glowY != null).map((e) => e.name),
        unorderedEquals(['모닥불', '가로등', '전구 가랜드', '랜턴']),
      );
      expect(forestItems[25].name, '시바견');
      expect(forestItems[25].cost, 5);
    },
  );

  test('new items persist and can be swapped, moved and refunded', () async {
    final dir = await Directory.systemTemp.createTemp('hbg-decor-');
    addTearDown(() => dir.delete(recursive: true));
    final b = Journal(dir);
    await expectLater(b.decorate(0, 25), throwsStateError);
    expect(b.plots.first, 0);
    b.entries = List.generate(
      45,
      (i) => Entry(0, DateTime(2026, 1, i + 1), '', null),
    );
    final balance = b.balance;
    for (int i = 13; i <= 28; i++) {
      await b.decorate(i - 13, i);
    }
    final paid = b.balance;
    await b.moveDecoration(12, 15);
    await b.moveDecoration(15, 24);
    final loaded = Journal(dir);
    await loaded.load();
    expect(loaded.balance, paid);
    expect(loaded.plots[12], 28);
    expect(loaded.plots[15], 0);
    expect(loaded.plots[24], 25);
    expect(
      loaded.plots.where((e) => e > 0),
      unorderedEquals(List.generate(16, (i) => 13 + i)),
    );
    for (int i = 0; i < Journal.plotCount; i++) {
      if (loaded.plots[i] != 0) await loaded.decorate(i, 0);
    }
    expect(loaded.balance, balance + 5);
  });

  testWidgets(
    'one rest buys Shiba and moving it never unlocks Haebom or costs extra',
    (t) async {
      t.view.physicalSize = const Size(320, 680);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final b = Journal();
      await b.finish('', null, restId: missions.indexWhere((m) => m.rest));
      await t.pumpWidget(MaterialApp(home: Scaffold(body: Forest(b))));
      Finder tile(int index) => find.byKey(ValueKey('plot-$index'));
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      for (final group in forestGroups.skip(3)) {
        await tap(find.text(group.$1));
        for (final id in group.$2) {
          expect(find.text(forestItems[id].name), findsOneWidget);
        }
      }
      await tap(find.text('시바견'));
      await tap(tile(12));
      expect(b.plots[12], 25);
      expect(b.balance, 0);
      await tap(find.text('이동'));
      await tap(tile(12));
      await tap(tile(6));
      expect(b.plots[6], 25);
      expect(b.plots[12], 1);
      await tap(tile(6));
      await tap(tile(7));
      expect(b.plots[7], 25);
      expect(b.plots[6], 0);
      expect(b.balance, 0);
      await tap(tile(7));
      await tap(tile(7));
      await tap(tile(5));
      expect(b.plots[7], 25);
      await tap(find.byTooltip('숲 감상하기'));
      expect(find.bySemanticsLabel('해봄이'), findsNothing);
      await tap(find.text('편집하기'));
      await tap(find.text('비우기'));
      await tap(tile(7));
      expect(b.plots[7], 0);
      expect(b.balance, 5);
    },
  );
}
