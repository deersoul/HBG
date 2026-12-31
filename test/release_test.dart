import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbg/history.dart';
import 'package:hbg/journal.dart';
import 'package:hbg/main.dart';

void main() {
  test(
    'first draw prefers a short start without overriding explicit filters',
    () {
      final book = Journal();
      expect(missions[book.draw()].minutes, lessThanOrEqualTo(5));
      expect(book.prefs.minutes, noTimeLimit);
      expect(
        book.options(book.prefs).any((i) => missions[i].minutes > 30),
        isTrue,
      );
      final special = Journal()..prefs.level = 3;
      expect(missions[special.draw()].level, 3);
    },
  );

  test('skipping a photo and review gives the same rewards', () async {
    final plain = Journal();
    final note = Journal();
    await plain.start(0);
    await note.start(0);
    await plain.finish('', null);
    await note.finish('한 번 올려다본 하늘', null);
    expect(plain.balance, note.balance);
    expect(plain.xp, note.xp);
    expect(plain.xp, greaterThan(0));
    expect(plain.balance, greaterThan(0));
    expect(awards(plain).first.earned, isTrue);
  });
  test(
    'unlimited time skips only duration and preserves older settings',
    () async {
      final dir = await Directory.systemTemp.createTemp('hbg-time-');
      addTearDown(() => dir.delete(recursive: true));
      final book = Journal(dir);
      expect(book.prefs.minutes, noTimeLimit);
      expect(
        book.options(book.prefs).length,
        missions.where((m) => !m.rest && m.cost == 0).length,
      );
      expect(
        book.prefs.matches(const Mission('긴 도전', '탐험', '', 900, true)),
        isTrue,
      );
      book.prefs.minutes = 30;
      await book.save();
      final next = Journal(dir);
      await next.load();
      expect(next.prefs.minutes, 30);
      expect(
        next.options(next.prefs).every((i) => missions[i].minutes <= 30),
        isTrue,
      );
      next.prefs.minutes = noTimeLimit;
      await next.save();
      await book.load();
      expect(book.prefs.minutes, noTimeLimit);
      expect(book.prefs.summary, contains('시간 제한 없음'));
    },
  );

  testWidgets('time filter can be selected, removed and reset', (t) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final book = Journal();
    await t.pumpWidget(Haebolka(book));
    await t.pump(const Duration(seconds: 3));
    Future<void> tap(Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    final apply = find.textContaining('개 미션에 적용하기');
    await tap(find.text(book.prefs.summary));
    await tap(find.text('5분'));
    await tap(apply);
    expect(book.prefs.minutes, 5);
    await tap(find.text(book.prefs.summary));
    await tap(find.text('시간 제한 없음'));
    await tap(apply);
    expect(book.prefs.minutes, noTimeLimit);
    await tap(find.text(book.prefs.summary));
    await tap(find.text('30분'));
    await tap(find.text('초기화'));
    await tap(apply);
    expect(book.prefs.minutes, noTimeLimit);
  });

  test('catalog keeps the original 1209 IDs and appends 16 unique rests', () {
    expect(groups.length, 12);
    expect(missions.take(1209).every((m) => !m.rest), isTrue);
    expect(missions.skip(1209).length, 16);
    expect(missions.skip(1209).every((m) => m.rest), isTrue);
    expect(missions.map((m) => m.title).toSet().length, missions.length);
    expect(missions.map((m) => m.detail).toSet().length, missions.length);
    for (final g in groups) {
      expect(
        missions.where((m) => m.group == g).length,
        greaterThanOrEqualTo(100),
      );
    }
    expect(missions.any((m) => m.detail.contains('@')), false);
  });
  test('filtered draws exclude the last 12 and respect limits', () {
    final b = Journal();
    b.prefs
      ..minutes = 10
      ..budget = 0
      ..company = 1
      ..place = 1
      ..level = 0
      ..categories = {'사진'};
    for (int i = 0; i < 120; i++) {
      final before = b.recent.take(12).toSet();
      final n = b.draw();
      expect(before.contains(n), false);
      final m = missions[n];
      expect(m.group, '사진');
      expect(m.minutes, lessThanOrEqualTo(10));
      expect(m.cost, 0);
      expect(m.outside, false);
      expect(m.level, 0);
    }
    b.prefs.categories = {'산책'};
    expect(b.options(b.prefs), isEmpty);
  });
  test(
    'rapid writes retain preferences, active mission, heart and audio switches',
    () async {
      final dir = await Directory.systemTemp.createTemp('hbg-prefs-');
      addTearDown(() => dir.delete(recursive: true));
      final b = Journal(dir);
      b.prefs
        ..minutes = 60
        ..categories = {'선행'}
        ..level = 3;
      final n = b.draw();
      b.music = false;
      await Future.wait([b.start(n), b.favorite(n), b.save()]);
      final c = Journal(dir);
      await c.load();
      expect(c.music, isFalse);
      expect(c.effects, isTrue);
      expect(c.active, n);
      expect(c.favorites, contains(n));
      expect(c.recent.first, n);
      expect(c.prefs.categories, {'선행'});
      await c.finish('완료', null);
      expect(c.xp, 70);
      expect(c.level, 2);
      expect(c.balance, 25);
      c.music = true;
      c.effects = false;
      await c.save();
      await b.load();
      expect(b.music, true);
      expect(b.effects, false);
      expect(b.active, isNull);
    },
  );
  test('badges retain best streak without counting duplicate days', () {
    final b = Journal();
    for (int i = 0; i < 8; i++) {
      b.entries.add(Entry(0, DateTime(2020, 2, i + 1), '', null));
    }
    b.entries.add(b.entries.first);
    expect(b.streak, 0);
    expect(b.bestStreak, 8);
    expect(awards(b).where((a) => a.earned).length, 3);
  });
  testWidgets(
    'music shortcut, settings, favorites, calendar and achievements',
    (t) async {
      t.view.physicalSize = const Size(360, 740);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final b = Journal()
        ..entries.add(Entry(0, DateTime.now(), '달력 테스트', null));
      await t.pumpWidget(Haebolka(b));
      await t.pump(const Duration(seconds: 3));
      Future<void> click(Finder f) async {
        await t.ensureVisible(f.first);
        await t.pumpAndSettle();
        await t.tap(f.first);
        await t.pumpAndSettle();
      }

      await click(find.byTooltip('배경음악 끄기'));
      expect(b.music, false);
      await click(find.byTooltip('설정'));
      await click(find.text('배경음악'));
      expect(b.music, true);
      await click(find.text('효과음'));
      expect(b.effects, false);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await click(find.text('챌린지'));
      await click(find.byTooltip('찜하기'));
      expect(b.favorites.length, 1);
      await click(find.text('찜 1'));
      expect(find.text('미션 1개'), findsOneWidget);
      await click(find.text('도전 기록'));
      await click(find.text('달력'));
      expect(find.text('달력 테스트'), findsOneWidget);
      await click(find.text('업적'));
      expect(find.text('첫걸음'), findsOneWidget);
    },
  );
}
