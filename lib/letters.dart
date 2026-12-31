import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'style.dart';

Future<void> showLetters(BuildContext context) async {
  final lines =
      (await DefaultAssetBundle.of(context).loadString('assets/letters.txt'))
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
  if (!context.mounted || lines.isEmpty) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: cream,
    builder: (_) => _LetterSheet(lines..shuffle()),
  );
}

class _LetterSheet extends StatefulWidget {
  final List<String> lines;
  const _LetterSheet(this.lines);

  @override
  State<_LetterSheet> createState() => _LetterState();
}

class _LetterState extends State<_LetterSheet> with WidgetsBindingObserver {
  static const channel = MethodChannel('hbg/letters');
  bool configured = false, enabled = false, busy = false, blocked = false;
  int index = 0;
  String? feedback;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _perform('status');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _perform('status');
  }

  Future<void> _perform(String method, [bool? receive]) async {
    if (busy) return;
    setState(() {
      busy = true;
      feedback = null;
    });
    try {
      if (method == 'settings') {
        await channel.invokeMethod<void>(method);
        return;
      }
      if (method == 'preview' || receive == true) {
        final granted = await channel.invokeMethod<bool>('permission');
        if (!mounted) return;
        if (granted != true) {
          blocked = true;
          return;
        }
        blocked = false;
      }
      if (method == 'preview') {
        final posted = await channel.invokeMethod<bool>(
          'preview',
          widget.lines[index],
        );
        blocked = posted != true;
        if (!blocked) feedback = '이 기기의 알림창에 편지 한 통을 보냈어요.';
        return;
      }
      final state = await channel.invokeMapMethod<String, bool>(
        method,
        receive,
      );
      configured = state?['configured'] == true;
      enabled = state?['enabled'] == true;
      blocked = state?['allowed'] != true && (enabled || blocked);
    } on MissingPluginException {
      if (method != 'status') feedback = '안드로이드 앱에서 알림을 확인해 주세요.';
    } on PlatformException {
      feedback = '알림 설정을 확인하지 못했어요. 다시 시도해 주세요.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          title('해봄이의 편지', 23),
          gap(18),
          paper(
            Column(
              children: [
                art('haebom', height: 88),
                gap(12),
                Text(
                  widget.lines[index],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: ink,
                    height: 1.6,
                  ),
                ),
                gap(8),
                label('해봄이가', 14, green),
                gap(4),
                TextButton.icon(
                  onPressed: busy
                      ? null
                      : () => setState(() {
                          index = (index + 1) % widget.lines.length;
                          feedback = null;
                        }),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('다른 편지 보기'),
                ),
              ],
            ),
          ),
          gap(12),
          if (configured) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: label('매일 저녁 8시에 받기', 17),
              subtitle: const Text('한국 시간 기준 · 하루 한 통'),
              value: enabled,
              onChanged: busy ? null : (value) => _perform('subscribe', value),
            ),
            label(
              '알림을 켜면 Google Firebase가 편지 발송에 필요한 기기별 설치 식별자를 처리해요.',
              13,
              sub,
            ),
          ] else if (!busy)
            label('지금은 내 기기에서만 알림을 미리 볼 수 있어요.', 14, sub),
          gap(12),
          if (blocked) ...[
            label('휴대전화에서 해볼까 알림을 허용해 주세요.', 14, sub),
            TextButton(
              onPressed: busy ? null : () => _perform('settings'),
              child: const Text('알림 설정 열기'),
            ),
          ] else
            action(
              '이 폰에 미리 보내기',
              Icons.mail_outline_rounded,
              busy ? null : () => _perform('preview'),
            ),
          if (feedback != null) ...[
            gap(10),
            Semantics(liveRegion: true, child: label(feedback!, 14, green)),
          ],
        ],
      ),
    ),
  );
}
