import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'journal.dart';
import 'letters.dart';
import 'style.dart';

const _channel = MethodChannel('hbg/letters');
const leapLetter = '달력에 하루가 더 생겼어. 반가워서 너한테 한 통 더 썼지. 다음 2월 29일에도 우리 여기서 만나자.';

DateTime koreanDay(DateTime now) {
  final local = now.toUtc().add(const Duration(hours: 9));
  return DateTime.utc(local.year, local.month, local.day);
}

String mailKey(DateTime day) => day.toIso8601String().substring(0, 10);

String dailyLetter(DateTime day, List<String> letters) {
  if (day.month == 2 && day.day == 29) return leapLetter;
  final index = DateTime.utc(
    2001,
    day.month,
    day.day,
  ).difference(DateTime.utc(2001)).inDays;
  return letters[index];
}

class Mailbox extends StatefulWidget {
  final Journal book;
  const Mailbox(this.book, {super.key});
  @override
  State<Mailbox> createState() => _MailboxState();
}

class _MailboxState extends State<Mailbox> with WidgetsBindingObserver {
  final _card = GlobalKey();
  List<String>? lines;
  Map<String, String> delivered = {};
  DateTime today = koreanDay(DateTime.now());
  DateTime? selected;
  Timer? midnight;
  int tab = 0;
  bool busy = false, failed = false;
  Journal get book => widget.book;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  @override
  void dispose() {
    midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      final data = lines ?? await loadLetters(context);
      if (data.length != 365) throw const FormatException();
      var received = delivered;
      if (!book.browser) {
        try {
          received =
              await _channel.invokeMapMethod<String, String>('received') ??
              received;
        } on MissingPluginException {
          // Date-based letters are also available without Android notifications.
        } on PlatformException {
          // Keep the last successful snapshot during a temporary platform error.
        }
      }
      if (!mounted) return;
      final now = DateTime.now().toUtc();
      setState(() {
        today = koreanDay(now);
        lines = data;
        delivered = received;
        failed = false;
      });
      midnight?.cancel();
      midnight = Timer(
        today.add(const Duration(hours: 15)).difference(now),
        _refresh,
      );
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  String body(DateTime day) =>
      book.savedLetters[mailKey(day)] ??
      delivered[mailKey(day)] ??
      dailyLetter(day, lines!);

  void toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> favorite(DateTime day) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await book.toggleLetter(mailKey(day), body(day));
    } catch (_) {
      toast('편지를 저장하지 못했어요. 저장 공간을 확인해 주세요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> export(bool share) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await precacheImage(const AssetImage('assets/haebom.png'), context);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || _card.currentContext == null) return;
      final boundary =
          _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(
        pixelRatio: 1080 / boundary.size.width,
      );
      try {
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        if (!mounted) return;
        final done = await _channel.invokeMethod<bool>(
          share ? 'shareImage' : 'saveImage',
          bytes!.buffer.asUint8List(),
        );
        if (!share && done == true) toast('편지 이미지를 저장했어요.');
      } finally {
        image.dispose();
      }
    } catch (_) {
      toast(share ? '공유 화면을 열지 못했어요.' : '이미지를 저장하지 못했어요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void back() {
    if (selected != null) {
      setState(() => selected = null);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: selected == null,
    onPopInvokedWithResult: (popped, _) {
      if (!popped && selected != null) setState(() => selected = null);
    },
    child: Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 570),
            child: Column(
              children: [
                bar(
                  '해봄이의 우체통',
                  back: back,
                  right: book.browser
                      ? null
                      : IconButton(
                          tooltip: '편지 알림 설정',
                          icon: const Icon(Icons.notifications_outlined),
                          onPressed: () => showLetters(context),
                        ),
                ),
                if (selected == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        for (final (i, name) in const [
                          '오늘의 편지',
                          '지난 편지',
                          '즐겨찾기',
                        ].indexed)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              child: Semantics(
                                selected: tab == i,
                                button: true,
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    backgroundColor: tab == i
                                        ? mint
                                        : Colors.transparent,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                      vertical: 9,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () => setState(() => tab = i),
                                  child: label(
                                    name,
                                    15,
                                    tab == i ? green : sub,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                Expanded(
                  child: failed
                      ? Center(
                          child: TextButton(
                            onPressed: _refresh,
                            child: const Text('편지 다시 불러오기'),
                          ),
                        )
                      : lines == null
                      ? const Center(child: CircularProgressIndicator())
                      : selected != null || tab == 0
                      ? reader(selected ?? today)
                      : archive(),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget reader(DateTime day) {
    final saved = book.savedLetters.containsKey(mailKey(day));
    return SingleChildScrollView(
      key: ValueKey(mailKey(day)),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 22),
      child: Column(
        children: [
          RepaintBoundary(
            key: _card,
            child: ColoredBox(
              color: cream,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: paper(
                  Column(
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.mark_email_read_outlined,
                            size: 20,
                            color: green,
                          ),
                          gap(8),
                          Expanded(child: label(dateLabel(day), 14, green)),
                          const Icon(
                            Icons.local_florist_outlined,
                            size: 20,
                            color: green,
                          ),
                        ],
                      ),
                      gap(20),
                      deer(118),
                      gap(18),
                      Text(
                        body(day).replaceAllMapped(
                          RegExp(r'([.!?]) '),
                          (m) => '${m[1]}\n',
                        ),
                        semanticsLabel: body(day),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 19,
                          height: 1.65,
                          letterSpacing: -.3,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                      gap(18),
                      label('해봄이가', 15, green, FontWeight.w700),
                      gap(22),
                      const Divider(height: 1, color: line),
                      gap(14),
                      Center(child: brand(17)),
                    ],
                  ),
                  radius: 20,
                  padding: const EdgeInsets.fromLTRB(22, 21, 22, 16),
                ),
              ),
            ),
          ),
          gap(8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            children: [
              TextButton.icon(
                onPressed: busy ? null : () => favorite(day),
                icon: Icon(
                  saved ? Icons.favorite : Icons.favorite_border,
                  color: saved ? const Color(0xffe35143) : green,
                  size: 20,
                ),
                label: Text(saved ? '즐겨찾기 해제' : '즐겨찾기 추가'),
              ),
              if (!book.browser) ...[
                TextButton.icon(
                  onPressed: busy ? null : () => export(false),
                  icon: const Icon(Icons.file_download_outlined, size: 20),
                  label: const Text('이미지 저장'),
                ),
                TextButton.icon(
                  onPressed: busy ? null : () => export(true),
                  icon: const Icon(Icons.share_outlined, size: 19),
                  label: const Text('공유'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget archive() {
    final days = tab == 1
        ? List.generate(365, (i) => today.subtract(Duration(days: i + 1)))
        : (book.savedLetters.keys
              .map((s) => DateTime.parse('${s}T00:00:00Z'))
              .toList()
            ..sort((a, b) => b.compareTo(a)));
    if (days.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.favorite_border, color: green, size: 36),
            gap(14),
            label('오래 간직하고 싶은 편지에', 16, sub),
            label('하트를 눌러 보세요.', 16, sub),
          ],
        ),
      );
    }
    return ListView.separated(
      key: PageStorageKey('mail-$tab'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      itemCount: days.length,
      separatorBuilder: (_, _) => gap(10),
      itemBuilder: (ctx, i) {
        final date = days[i];
        final saved = book.savedLetters.containsKey(mailKey(date));
        return InkWell(
          onTap: () => setState(() => selected = date),
          child: paper(
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      label(dateLabel(date), 13, green),
                      gap(5),
                      Text(
                        body(date),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          color: ink,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: saved ? '즐겨찾기 해제' : '즐겨찾기 추가',
                  onPressed: busy ? null : () => favorite(date),
                  icon: Icon(
                    saved ? Icons.favorite : Icons.favorite_border,
                    color: saved ? const Color(0xffe35143) : sub,
                  ),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(17, 15, 4, 15),
          ),
        );
      },
    );
  }
}
