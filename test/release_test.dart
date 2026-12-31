import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbg/history.dart';
import 'package:hbg/journal.dart';
import 'package:hbg/main.dart';

void main() {
  test(
    'catalog has 12 categories, 1209 unique titles and concrete prompts',
    () {
      expect(groups.length, 12);
      expect(missions.length, 1209);
      expect(missions.map((m) => m.title).toSet().length, missions.length);
      expect(missions.map((m) => m.detail).toSet().length, missions.length);
      for (final g in groups) {
        expect(
          missions.where((m) => m.group == g).length,
          greaterThanOrEqualTo(100),
        );
      }
      expect(missions.any((m) => m.detail.contains('@')), false);
    },
  );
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
