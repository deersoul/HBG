import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbg/forest.dart';
import 'package:hbg/journal.dart';
import 'package:hbg/browse.dart';

void main() {
  test(
    'prior credits carry over once and only normal rewards accrue',
    () async {
      final dir = await Directory.systemTemp.createTemp('hbg-credit-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/journal.json');
      final entries = List.generate(
        9,
        (i) => Entry(0, DateTime(2026, 1, i + 1), '후기', 'photo-$i.jpg'),
      );
      final plots = List.filled(25, 0)..fillRange(0, 11, 1);
      await file.writeAsString(
        jsonEncode({
          'entries': entries,
          'plots': plots,
          'savedLetters': {'2026-01-01': '응원'},
          'treeNuts': 5,
          'keepsakes': ['old'],
          'viewedMemories': ['old'],
        }),
      );
      final book = Journal(dir);
      await book.load();
      expect(book.balance, 0);
      await book.start(0);
      await book.finish('', null);
      expect(book.balance, missions[0].nuts);
      await book.save();
      final next = Journal(dir);
      await next.load();
      expect(next.balance, book.balance);
      expect(next.entries.length, 10);
      expect(next.entries.last.review, '후기');
      expect(next.entries.last.photo, 'photo-8.jpg');
      expect(next.plots, plots);
      expect(next.savedLetters['2026-01-01'], '응원');
      final saved = jsonDecode(await file.readAsString()) as Map;
      for (final field in ['treeNuts', 'keepsakes', 'viewedMemories']) {
        expect(saved.containsKey(field), isFalse);
      }
    },
  );

  test(
    'existing 3x3 forest keeps positions, costs and journal after reload',
    () async {
      final dir = await Directory.systemTemp.createTemp('hbg-upgrade-');
      addTearDown(() => dir.delete(recursive: true));
      final book = Journal(dir);
      for (int i = 0; i < 20; i++) {
        book.entries.add(Entry(0, DateTime(2025, 1, i + 1), '기록', null));
      }
      book.plots = [1, 2, 3, 3, 1, 2, 2, 3, 1];
      final balance = book.balance;
      await book.save();
      final next = Journal(dir);
      await next.load();
      expect(next.plots, [
        0,
        0,
        0,
        0,
        0,
        0,
        1,
        3,
        2,
        0,
        0,
        2,
        1,
        3,
        0,
        0,
        3,
        2,
        1,
        0,
        0,
        0,
        0,
        0,
        0,
      ]);
      expect(next.balance, balance);
      expect(next.entries.length, 20);
      await next.decorate(24, 12);
      expect(next.balance, balance - 5);
      final raw = jsonDecode(
        await File('${dir.path}/journal.json').readAsString(),
      );
      expect(raw['plots'], hasLength(25));
      await book.load();
      expect(book.plots, next.plots);
      await book.decorate(24, 10);
      expect(book.balance, balance - 10);
      await book.decorate(24, 0);
      expect(book.balance, balance);
    },
  );

  testWidgets('25 distinct diamond targets, lights, preview and refund', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 680);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final book = Journal();
    for (int i = 0; i < 30; i++) {
      book.entries.add(Entry(0, DateTime(2025, 1, i + 1), '', null));
    }
    final start = book.balance;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Forest(book))));
    Finder tile(int i) => find.byKey(ValueKey('plot-$i'));
    Future<void> tap(Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(find.text('조명'));
    await tap(find.text('랜턴'));
    for (int i = 0; i < 25; i++) {
      await tap(tile(i));
      expect(book.plots[i], 12);
    }
    expect(book.balance, start + 5 - 125);
    await tap(find.text('전구 가랜드'));
    await tap(tile(12));
    expect(book.plots[12], 11);
    await tap(find.byTooltip('밤으로 보기'));
    await tap(find.byTooltip('숲 감상하기'));
    expect(tile(12), findsNothing);
    expect(find.bySemanticsLabel('해봄이'), findsOneWidget);
    await tap(find.text('편집하기'));
    await tap(find.text('비우기'));
    await tap(tile(12));
    expect(book.balance, start + 5 - 120);
    await tap(find.text('캠핑·소품'));
    expect(find.text('연못'), findsOneWidget);
  });

  testWidgets('Haebom unlocks at level 3 without occupying a plot', (t) async {
    final book = Journal();
    for (int i = 0; i < 9; i++) {
      book.entries.add(Entry(0, DateTime(2025, 1, i + 1), '', null));
    }
    Future<void> show() async {
      await t.pumpWidget(MaterialApp(home: Scaffold(body: Forest(book))));
      await t.pumpAndSettle();
    }

    await show();
    expect(book.level, 2);
    expect(find.bySemanticsLabel('해봄이'), findsNothing);
    book.entries.add(Entry(0, DateTime.now(), '', null));
    await show();
    expect(book.level, 3);
    expect(find.bySemanticsLabel('해봄이'), findsOneWidget);
    expect(book.plots.where((id) => id != 0), [1]);
  });

  testWidgets('developer info opens and closes over settings', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => settings(context, Journal()),
              child: const Text('열기'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('열기'));
    await t.pumpAndSettle();
    await t.tap(find.text('개발자 정보'));
    await t.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    expect(find.text('개발자 사슴'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/developer-deer.png')),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(TextButton, 'https://blog.naver.com/deersoul6662'),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.textContaining('해볼까')),
      findsNothing,
    );
    expect(find.textContaining('github.com'), findsNothing);
    await t.tap(find.text('닫기'));
    await t.pumpAndSettle();
    expect(find.text('배경음악'), findsOneWidget);
    await t.tap(find.text('개인정보처리방침'));
    await t.pumpAndSettle();
    expect(find.textContaining('해볼까 개인정보처리방침'), findsOneWidget);
    expect(find.textContaining('deersoul6662@naver.com'), findsOneWidget);
    await t.tap(find.byTooltip('돌아가기'));
    await t.pumpAndSettle();
    expect(find.text('개발자 정보'), findsOneWidget);
  });
}
