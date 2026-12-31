import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbg/forest.dart';
import 'package:hbg/journal.dart';
import 'package:hbg/memory_oak.dart';
import 'package:hbg/memory_tree.dart';

List<Entry> sample(int count) => List.generate(
  count,
  (i) => Entry(i % 9, DateTime(2025, 12, 31 - i), '기록 $i', null),
);

void main() {
  test(
    'every milestone pays exactly once, including rest, and survives reload',
    () async {
      final dir = await Directory.systemTemp.createTemp('hbg-memory-');
      addTearDown(() => dir.delete(recursive: true));
      final rest = missions.indexWhere((m) => m.rest);
      for (final (stage, n) in Journal.growthAt.indexed.skip(1)) {
        final entries = sample(n - 1);
        await File(
          '${dir.path}/journal.json',
        ).writeAsString(jsonEncode({'entries': entries}));
        final book = Journal(dir);
        await book.load();
        expect(book.treeStage, stage - 1);
        final before = book.balance;
        expect(before, entries.fold<int>(0, (a, e) => a + e.mission.nuts));
        await book.start(0);
        if (stage.isOdd) {
          await book.finish('', null, restId: rest);
          expect(book.active, 0);
        } else {
          await book.finish('', null);
        }
        final paid = before + book.entries.first.mission.nuts + 5;
        expect(book.treeStage, stage);
        expect(book.balance, paid);
        await book.remember(book.entries.first);
        await book.remember(book.entries.first, toggle: true);
        await book.save();
        final next = Journal(dir);
        await next.load();
        expect(next.balance, paid);
        expect(next.entries.length, n);
        expect(next.keepsakes.single, next.entries.first.memoryKey);
        expect(next.viewedMemories.single, next.entries.first.memoryKey);
        await next.finish('', null, restId: rest);
        expect(next.balance, paid + missions[rest].nuts);
        expect(next.lastGrowthBonus, 0);
      }
    },
  );
  test('existing milestone and rereads never grant a second bonus', () async {
    final book = Journal()..entries = sample(10);
    final initial = book.balance;
    await book.save();
    await book.remember(book.entries.last);
    await book.remember(book.entries.last, toggle: true);
    await book.remember(book.entries.last, toggle: true);
    expect(book.keepsakes, isEmpty);
    expect(book.balance, initial);
    expect(book.treeStage, 2);
  });
  test(
    'branch order covers all entries and random avoids recently seen fruit',
    () async {
      final book = Journal()..entries = sample(25);
      final ordered = branchOrder(book.entries);
      expect(ordered.toSet(), book.entries.toSet());
      expect(ordered[1], book.entries.last);
      expect(groups.map(fruitColor).toSet(), hasLength(6));
      final random = Random(42);
      for (int i = 0; i < 50; i++) {
        final e = pickMemory(book, random);
        expect(book.viewedMemories, isNot(contains(e.memoryKey)));
        await book.remember(e);
      }
      expect(book.viewedMemories, hasLength(12));
      final single = Journal()..entries = sample(1);
      await single.remember(single.entries.single);
      expect(pickMemory(single, random), single.entries.single);
    },
  );
  testWidgets('forest opens a free tree with no memories or deer', (t) async {
    final book = Journal();
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Forest(book))));
    expect(find.bySemanticsLabel('해봄이'), findsNothing);
    await t.tap(find.text('추억나무'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('첫 추억은 어떤 날일까요?'), findsOneWidget);
    expect(find.text('추억 하나 꺼내볼까?'), findsNothing);
    expect(book.plots, hasLength(25));
    await t.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    '12 fruit, paging, keepsake, archive and random on narrow devices',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final book = Journal()..entries = sample(13);
      final before = book.balance;
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              disableAnimations: true,
            ),
            child: MemoryTree(book),
          ),
        ),
      );
      Future<void> tap(String title) async {
        final f = find.text(title);
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      expect(find.byKey(const ValueKey('fruit-11')), findsOneWidget);
      expect(find.byKey(const ValueKey('fruit-12')), findsNothing);
      await tap('다른 열매 보기');
      expect(
        t.widget<MemoryOak>(find.byType(MemoryOak)).fruit.first,
        book.entries[6],
      );
      await t.tap(find.byKey(const ValueKey('fruit-0')));
      await t.pumpAndSettle();
      expect(find.text('기록 6'), findsOneWidget);
      await tap('간직하기');
      expect(book.keepsakes.single, book.entries[6].memoryKey);
      await t.tap(find.byTooltip('돌아가기'));
      await t.pumpAndSettle();
      await tap('전체 · 간직한 추억');
      await tap('간직한 추억 1');
      expect(find.text('기록 6'), findsOneWidget);
      await t.tap(find.byTooltip('돌아가기'));
      await t.pumpAndSettle();
      await tap('추억 하나 꺼내볼까?');
      expect(find.text('그날의 추억'), findsOneWidget);
      expect(book.viewedMemories, hasLength(2));
      expect(book.entries, hasLength(13));
      expect(book.balance, before);
    },
  );
}
