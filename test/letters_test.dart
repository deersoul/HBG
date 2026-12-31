import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbg/browse.dart';
import 'package:hbg/journal.dart';
import 'package:hbg/letters.dart';
import 'package:hbg/mailbox.dart';
import 'package:hbg/main.dart';

import '../tool/preview_assets.dart';

void main() {
  const channel = MethodChannel('hbg/letters');

  test('Korean midnight and leap day use the sender calendar', () {
    final lines = File('assets/letters.txt').readAsLinesSync();
    expect(lines.length, 365);
    expect(
      File('tool/letter_push/send.cjs').readAsStringSync(),
      contains(leapLetter),
    );
    expect(
      dailyLetter(koreanDay(DateTime.utc(2028, 2, 28, 14, 59)), lines),
      lines[58],
    );
    expect(
      dailyLetter(koreanDay(DateTime.utc(2028, 2, 28, 15)), lines),
      leapLetter,
    );
    expect(
      dailyLetter(koreanDay(DateTime.utc(2028, 2, 29, 15)), lines),
      lines[59],
    );
    expect(
      dailyLetter(koreanDay(DateTime.utc(2026, 12, 31, 15)), lines),
      lines.first,
    );
  });

  test(
    'rest preserves a regular mission, filters, favorites and old saves',
    () async {
      final dir = await Directory.systemTemp.createTemp('hbg-rest-');
      addTearDown(() => dir.delete(recursive: true));
      await File('${dir.path}/journal.json').writeAsString(
        '{"active":1208,"favorites":[0],"entries":[],"recent":[2]}',
      );
      final book = Journal(dir);
      await book.load();
      book.prefs.level = 3;
      final pool = List.generate(16, (_) => book.drawRest());
      expect(pool.toSet().length, 16);
      expect(
        pool.every(
          (id) =>
              missions[id].rest &&
              missions[id].cost == 0 &&
              missions[id].minutes <= 3,
        ),
        isTrue,
      );
      expect(book.drawRest(), isNot(pool.last));
      await book.finish('휴식', null, restId: pool.first);
      await book.toggleLetter('2028-02-29', leapLetter);
      final next = Journal(dir);
      await next.load();
      expect(next.active, 1208);
      expect(next.entries.single.review, '휴식');
      expect(next.xp, 10);
      expect(next.streak, 1);
      expect(next.bestStreak, 1);
      expect(next.balance, 5);
      expect(next.recent, [2]);
      expect(next.favorites, {0});
      expect(next.prefs.level, 3);
      expect(next.savedLetters, {'2028-02-29': leapLetter});
      await next.toggleLetter('2028-02-29', leapLetter);
      await book.load();
      expect(book.savedLetters, isEmpty);
    },
  );

  testWidgets('home links to dated mail, saved snapshots and archive', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final book = Journal();
    final today = koreanDay(DateTime.now());
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'received') return {mailKey(today): '실제로 도착한 문구'};
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await t.pumpWidget(
      DefaultAssetBundle(bundle: PreviewAssets(), child: Haebolka(book)),
    );
    await t.pump(const Duration(seconds: 3));
    Future<void> tap(String label) async {
      final f = find.text(label);
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap('해봄이의 우체통');
    expect(find.text('실제로 도착한 문구'), findsOneWidget);
    await tap('즐겨찾기 추가');
    await tap('지난 편지');
    await tap(dateLabel(today.subtract(const Duration(days: 1))));
    expect(find.text('이미지 저장'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await tap('즐겨찾기');
    await tap('실제로 도착한 문구');
    await tap('즐겨찾기 해제');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('하트를 눌러 보세요.'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(book.savedLetters, isEmpty);
  });

  testWidgets('launch prompt respects permission, opt-out and deferral', (
    t,
  ) async {
    final messenger = t.binding.defaultBinaryMessenger;
    final calls = <String>[];
    final state = {
      'configured': true,
      'enabled': true,
      'allowed': false,
      'canAsk': true,
    };
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'permission') return state['allowed'];
      if (call.method == 'status') return state;
      expect(call.arguments, isTrue);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => offerLetters(context),
              child: const Text('start'),
            ),
          ),
        ),
      ),
    );
    Future<void> tap(String text) async {
      await t.tap(find.text(text));
      await t.pumpAndSettle();
    }

    await tap('start');
    await tap('다음에');
    expect(calls, ['status']);
    await tap('start');
    await tap('편지 받기');
    expect(calls.last, 'permission');
    expect(calls, isNot(contains('subscribe')));
    state['canAsk'] = false;
    await tap('start');
    await tap('알림 설정 열기');
    expect(calls.last, 'settings');
    state['allowed'] = true;
    await tap('start');
    expect(find.byType(AlertDialog), findsNothing);
    state['enabled'] = false;
    await tap('start');
    await tap('편지 받기');
    expect(calls.last, 'subscribe');
    state['configured'] = false;
    await tap('start');
    expect(find.byType(AlertDialog), findsNothing);
  });

  for (final configured in [false, true]) {
    testWidgets(
      'preview is independent of daily opt-in (Firebase $configured)',
      (t) async {
        t.view.physicalSize = const Size(360, 720);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final calls = <String>[];
        bool enabled = false, allowed = false;
        String? preview;
        final messenger = t.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          if (call.method == 'permission') return allowed;
          if (call.method == 'settings') return null;
          if (call.method == 'preview') {
            preview = call.arguments as String;
            return true;
          }
          if (call.method == 'subscribe') enabled = call.arguments as bool;
          return {
            'configured': configured,
            'enabled': enabled,
            'allowed': allowed,
          };
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        final book = Journal();
        await t.pumpWidget(
          DefaultAssetBundle(
            bundle: PreviewAssets(),
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => settings(context, book),
                    child: const Text('열기'),
                  ),
                ),
              ),
            ),
          ),
        );
        Future<void> tap(String s) async {
          await t.ensureVisible(find.text(s));
          await t.pumpAndSettle();
          await t.tap(find.text(s));
          await t.pumpAndSettle();
        }

        await tap('열기');
        await tap('해봄이의 편지');
        expect(calls, ['status']);
        expect(
          find.text('매일 저녁 8시에 받기'),
          configured ? findsOneWidget : findsNothing,
        );
        await tap('다른 편지 보기');
        expect(calls, ['status']);
        await tap('이 폰에 미리 보내기');
        expect(preview, isNull);
        expect(find.text('알림 설정 열기'), findsOneWidget);
        allowed = true;
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
        await tap('이 폰에 미리 보내기');
        expect(find.text(preview!), findsOneWidget);
        expect(calls, isNot(contains('subscribe')));
        expect(enabled, isFalse);
        if (configured) {
          await tap('매일 저녁 8시에 받기');
          expect(enabled, isTrue);
          await tap('매일 저녁 8시에 받기');
          expect(enabled, isFalse);
        }
        expect(book.entries, isEmpty);
        expect(book.balance, 0);
      },
    );
  }
}
