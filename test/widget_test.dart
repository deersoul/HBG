import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbg/journal.dart';
import 'package:hbg/main.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  testWidgets(
    'rest rerolls and completes without replacing the active challenge',
    (t) async {
      t.view.physicalSize = const Size(360, 700);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final book = Journal()..active = 3;
      await t.pumpWidget(Haebolka(book));
      await t.pump(const Duration(seconds: 3));
      Future<void> tap(String text) async {
        final f = find.text(text);
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tap('오늘은 쉬어가기');
      await tap('다른 휴식 보기');
      await tap('쉬었어요');
      await tap('완료하고 보상 받기');
      expect(book.entries.single.mission.rest, isTrue);
      expect(book.active, 3);
      await tap('홈');
      expect(find.text('이어서 도전하기'), findsOneWidget);
    },
  );
  testWidgets('two second intro and timed double back on home', (t) async {
    int exits = 0;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );
    await t.pumpWidget(Haebolka(Journal()));
    await t.pump(const Duration(milliseconds: 1999));
    expect(find.text('오늘은 평소와 조금 다르게,'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 1));
    expect(find.text('오늘은 뭐 해볼까?'), findsOneWidget);
    await t.tap(find.text('나의 숲'));
    await t.pumpAndSettle();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('오늘은 뭐 해볼까?'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pump();
    expect(find.textContaining('한 번 더'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 2100));
    await t.binding.handlePopRoute();
    await t.pump(const Duration(milliseconds: 300));
    expect(exits, 0);
    await t.binding.handlePopRoute();
    await t.pump();
    expect(exits, 1);
  });
  test('forest placement, cost and refund persist', () async {
    final dir = await Directory.systemTemp.createTemp('hbg-forest-');
    addTearDown(() => dir.delete(recursive: true));
    final book = Journal(dir);
    await book.start(2);
    await book.finish('', null);
    await book.decorate(2, 1);
    expect(book.balance, 0);
    await expectLater(book.decorate(3, 3), throwsStateError);
    final next = Journal(dir);
    await next.load();
    expect(next.plots[2], 1);
    await next.decorate(2, 0);
    expect(next.balance, 5);
  });
  test(
    'photo, review and both survive reopening without the original file',
    () async {
      final dir = await Directory.systemTemp.createTemp('hbg-test-');
      addTearDown(() => dir.delete(recursive: true));
      final original = await File(
        'assets/sky.png',
      ).copy('${dir.path}/source.png');
      final journal = Journal(dir);
      await journal.start(3);
      final reopened = Journal(dir);
      await reopened.load();
      expect(reopened.active, 3);
      await reopened.finish('', XFile(original.path));
      await reopened.start(0);
      await reopened.finish('파란 하늘', null);
      await reopened.start(1);
      await reopened.finish('산책했어요', XFile(original.path));
      await original.delete();
      await journal.load();
      expect(journal.active, isNull);
      expect(journal.entries.map((e) => e.id), [1, 0, 3]);
      expect(journal.entries.map((e) => e.review), ['산책했어요', '파란 하늘', '']);
      expect(journal.entries[1].photo, isNull);
      for (final index in [0, 2]) {
        expect(
          await journal.photo(journal.entries[index].photo!).length(),
          await File('assets/sky.png').length(),
        );
      }
    },
  );
  testWidgets('compact phone can complete a mission and reopen review', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 700);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(Haebolka(Journal()));
    await t.pump(const Duration(seconds: 3));
    Future<void> tap(String text) async {
      final f = find.text(text);
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap('오늘의 미션 뽑기');
    await tap('도전해볼까?');
    await tap('미션 마무리하기');
    await t.enterText(find.byType(TextField), '처음 해 봤어요!');
    await tap('완료하고 보상 받기');
    await tap('처음 해 봤어요!');
    expect(find.text('도전 돌아보기'), findsOneWidget);
    expect(find.text('처음 해 봤어요!'), findsOneWidget);
  });
}
