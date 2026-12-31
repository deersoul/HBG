import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hbg/browse.dart';
import 'package:hbg/journal.dart';
import 'package:hbg/letters.dart';

class _TestBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (key == 'assets/letters.txt') return File(key).readAsStringSync();
    return rootBundle.loadString(key, cache: cache);
  }
}

void main() {
  const channel = MethodChannel('hbg/letters');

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
            bundle: _TestBundle(),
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
