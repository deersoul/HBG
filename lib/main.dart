import 'dart:async';
import 'forest.dart';
import 'package:flutter/foundation.dart';
import 'browse.dart';
import 'sound.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'journal.dart';
import 'letters.dart';
import 'mailbox.dart';
import 'style.dart';
import 'records.dart';
import 'history.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: cream,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  try {
    final book = kIsWeb
        ? Journal.browser()
        : Journal(await getApplicationDocumentsDirectory());
    await book.load();
    Sound.instance.attach(book);
    runApp(Haebolka(book));
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('기록을 열 수 없어요. 앱을 다시 실행해 주세요.')),
        ),
      ),
    );
  }
}

class Haebolka extends StatelessWidget {
  const Haebolka(this.book, {super.key});
  final Journal book;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '해볼까',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Pretendard',
      scaffoldBackgroundColor: cream,
      colorScheme: ColorScheme.fromSeed(
        brightness: Brightness.light,
        seedColor: green,
        primary: green,
        surface: cream,
        onSurface: ink,
      ),
      splashFactory: InkRipple.splashFactory,
    ),
    builder: (context, child) =>
        Listener(onPointerDown: (_) => Sound.instance.gesture(), child: child),
    home: Dashboard(book),
  );
}

class Dashboard extends StatefulWidget {
  const Dashboard(this.book, {super.key});
  final Journal book;
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  Journal get book => widget.book;
  int get count => book.entries.length;
  bool intro = true;
  int tab = 0;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) timer = Timer(const Duration(seconds: 2), dismiss);
    });
  }

  void dismiss() {
    timer?.cancel();
    setState(() => intro = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !book.browser) unawaited(offerLetters(context));
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    exitTimer?.cancel();
    super.dispose();
  }

  Future<void> open({int? id}) async {
    exitTimer?.cancel();
    ScaffoldMessenger.of(context).clearSnackBars();
    final prior = awards(
      book,
    ).where((a) => a.earned).map((a) => a.title).toSet();
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => Challenge(book, initial: id)),
    );
    if (!mounted) return;
    setState(() {
      if (result == true) tab = 3;
    });
    if (result == true) {
      Sound.instance.cue('win');
      final earned = awards(book)
          .where((a) => a.earned && !prior.contains(a.title))
          .map((a) => a.title)
          .join(' · ');
      final reward = book.entries.first.mission;
      final growth = book.lastGrowthBonus;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '도전 성공!   +${reward.xp} EXP   ·   도토리 +${reward.nuts}개'
            '\n추억나무에 열매가 열렸어요.'
            '${growth > 0 ? '\n나무 성장 보너스  ·  도토리 +$growth개' : ''}'
            '${earned.isEmpty ? '' : '\n새 배지  $earned'}',
          ),
          duration: Duration(seconds: growth > 0 ? 4 : 2),
        ),
      );
    }
  }

  Timer? exitTimer;
  void back(bool popped, Object? result) {
    if (popped || intro) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    if (tab != 0) {
      setState(() => tab = 0);
      return;
    }
    if (kIsWeb) return;
    if (exitTimer?.isActive == true) {
      exitTimer?.cancel();
      SystemNavigator.pop();
      return;
    }
    exitTimer = Timer(const Duration(seconds: 2), () {});
    messenger.showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: Duration(milliseconds: 1700),
        content: Text('한 번 더 누르면 해볼까가 종료돼요.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (intro) {
      return PopScope(
        canPop: false,
        child: Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, b) => Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: b.maxHeight * .075,
                    child: vista(b.maxHeight * .6, intro: true),
                  ),
                  Positioned(
                    bottom: b.maxHeight * .16,
                    child: Column(
                      children: [
                        brand(b.maxHeight < 520 ? 32 : 55),
                        gap(b.maxHeight * .024),
                        label('오늘은 평소와 조금 다르게,', 17, ink),
                        gap(3),
                        label('가벼운 랜덤 미션으로 잠깐 쉬어 가요.', 16, sub),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 14,
                    child: SizedBox(
                      width: 112,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(seconds: 2),
                        builder: (context, value, _) => LinearProgressIndicator(
                          value: value,
                          color: green,
                          backgroundColor: line,
                          minHeight: 3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: back,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: switch (tab) {
                1 => Library(book, open),
                2 => Forest(book),
                3 => History(book),
                _ => home(),
              },
            ),
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: line)),
            color: cream,
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                children: [
                  for (final (i, item) in const [
                    (Icons.home_rounded, '홈'),
                    (Icons.casino_rounded, '챌린지'),
                    (Icons.forest_rounded, '나의 숲'),
                    (Icons.menu_book_rounded, '도전 기록'),
                  ].indexed)
                    Expanded(
                      child: Semantics(
                        selected: tab == i,
                        button: true,
                        child: InkWell(
                          onTap: () {
                            exitTimer?.cancel();
                            ScaffoldMessenger.of(context).clearSnackBars();
                            setState(() => tab = i);
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.$1,
                                color: tab == i ? green : sub,
                                size: 26,
                              ),
                              gap(3),
                              label(
                                item.$2,
                                13,
                                tab == i ? green : sub,
                                tab == i ? FontWeight.bold : FontWeight.w500,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget home() => LayoutBuilder(
    builder: (context, b) {
      final h = (b.maxHeight - 423).clamp(
        160.0,
        (b.maxWidth * .8).clamp(160.0, 480.0),
      );
      return ListView(
        padding: EdgeInsets.zero,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 10, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(flex: 4, child: FittedBox(child: brand())),
                const Spacer(),
                coin(book.balance),
                IconButton(
                  tooltip: book.music ? '배경음악 끄기' : '배경음악 켜기',
                  icon: Icon(
                    book.music ? Icons.music_note : Icons.music_off_outlined,
                    color: book.music ? green : sub,
                  ),
                  onPressed: () async {
                    setState(() => book.music = !book.music);
                    Sound.instance.sync();
                    try {
                      await book.save();
                    } catch (_) {
                      if (context.mounted) message(context, '설정을 저장하지 못했어요.');
                    }
                  },
                ),
                IconButton(
                  tooltip: '설정',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () async {
                    await settings(context, book);
                    if (mounted) setState(() {});
                  },
                ),
              ],
            ),
          ),
          gap(6),
          vista(h),
          gap(10),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.eco_outlined, color: green, size: 19),
                      gap(5),
                      label(
                        count == 0 ? '가볍게 한 걸음' : '작은 도전 $count개 완료',
                        14,
                        green,
                      ),
                      gap(8),
                      label('·   나의 숲 Lv. ${book.level}', 14, sub),
                    ],
                  ),
                ),
                gap(11),
                title(
                  book.active == null
                      ? '오늘은 뭐 해볼까?'
                      : missions[book.active!].title,
                  32,
                ),
                gap(9),
                label(
                  book.active == null
                      ? '마음이 가는 미션 하나만 골라 보세요.'
                      : '천천히 해도 좋아요. 기록은 남기고 싶을 때만.',
                  16,
                  sub,
                  FontWeight.w500,
                ),
                gap(16),
                if (book.active == null)
                  paper(
                    Column(
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: filters,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(7, 7, 4, 14),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.tune_rounded,
                                  color: green,
                                  size: 21,
                                ),
                                gap(9),
                                Expanded(child: label(book.prefs.summary, 15)),
                                gap(4),
                                label('변경', 13, green),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: green,
                                  size: 19,
                                ),
                              ],
                            ),
                          ),
                        ),
                        action(
                          '오늘의 미션 뽑기',
                          Icons.shuffle_rounded,
                          () => open(),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(10),
                    radius: 20,
                  )
                else
                  action('이어서 도전하기', Icons.play_arrow_rounded, () => open()),
                gap(9),
                LayoutBuilder(
                  builder: (ctx, box) {
                    final narrow =
                        box.maxWidth < 270 ||
                        MediaQuery.textScalerOf(ctx).scale(15) > 17;
                    final shortcuts = [
                      TextButton.icon(
                        onPressed: () => open(id: book.drawRest()),
                        icon: const Icon(Icons.local_cafe_outlined, size: 20),
                        label: label('오늘은 쉬어가기', 15, green),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          exitTimer?.cancel();
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => Mailbox(book)),
                          );
                        },
                        icon: const Icon(Icons.mail_outline_rounded, size: 20),
                        label: label('해봄이의 우체통', 15, green),
                      ),
                    ];
                    if (narrow) {
                      return Center(
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          children: shortcuts,
                        ),
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: shortcuts.first),
                        Container(width: 1, height: 16, color: line),
                        Expanded(child: shortcuts.last),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Future<void> filters() async {
    exitTimer?.cancel();
    ScaffoldMessenger.of(context).clearSnackBars();
    final p = await showModalBottomSheet<Preferences>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => Filters(book),
    );
    if (p == null || !mounted) return;
    setState(() => book.prefs = p);
    try {
      await book.save();
    } catch (_) {
      if (mounted) message(context, '조건을 저장하지 못했어요.');
    }
  }
}

class Challenge extends StatefulWidget {
  final Journal book;
  final int? initial;
  const Challenge(this.book, {this.initial, super.key});
  @override
  State<Challenge> createState() => _ChallengeState();
}

class _ChallengeState extends State<Challenge> {
  Journal get book => widget.book;
  late int id;
  int animation = 0;
  @override
  void initState() {
    super.initState();
    id = widget.initial ?? book.active ?? book.draw();
    if (widget.initial == null && book.active == null) announce();
  }

  void announce() {
    Sound.instance.cue('draw');
    book.save().catchError((Object e) {
      if (mounted) message(context, '추천 기록을 저장하지 못했어요.');
    });
  }

  void reroll() {
    if (missions[id].rest) {
      setState(() {
        id = book.drawRest(id);
        animation++;
      });
      return;
    }
    if (book.options(book.prefs).length == 1 &&
        book.prefs.matches(missions[id])) {
      message(context, '현재 조건에 맞는 미션이 하나예요. 홈에서 조건을 넓혀 보세요.');
      return;
    }
    setState(() {
      id = book.draw(id);
      animation++;
    });
    announce();
  }

  bool busy = false;
  Future<void> proceed() async {
    if (busy) return;
    if (book.active == id || missions[id].rest) {
      final done = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => Review(book, restId: missions[id].rest ? id : null),
        ),
      );
      if (mounted && done == true) Navigator.pop(context, true);
      return;
    }
    if (book.active != null) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('도전을 바꿀까요?'),
          content: Text(
            '진행 중인 ‘${missions[book.active!].title}’ 대신 이 도전을 시작해요.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('바꾸기'),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
    }
    setState(() => busy = true);
    try {
      await book.start(id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('저장 공간을 확인해 주세요.')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = missions[id];
    final active = book.active == id;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            bar(
              m.rest
                  ? '오늘은 쉬어가기'
                  : active
                  ? '진행 중인 도전'
                  : '오늘의 미션',
              right: FavoriteButton(book, id),
              back: () => Navigator.pop(context),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, b) => SingleChildScrollView(
                  child: Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 540),
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
                      child: Column(
                        children: [
                          TweenAnimationBuilder<double>(
                            key: ValueKey(animation),
                            duration: const Duration(milliseconds: 580),
                            tween: Tween(begin: 0.0, end: 1.0),
                            curve: Curves.easeOutBack,
                            builder: (ctx, value, child) => Transform.rotate(
                              angle: (1 - value) * -.38,
                              child: Transform.scale(
                                scale: .25 + .75 * value,
                                child: child,
                              ),
                            ),
                            child: KeyedSubtree(
                              key: ValueKey(id),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: m.rest
                                    ? deer(
                                        (b.maxHeight - 455).clamp(130.0, 206.0),
                                      )
                                    : art(
                                        'gift',
                                        height: (b.maxHeight - 460).clamp(
                                          140.0,
                                          255.0,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          gap(13),
                          paper(
                            Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    tag(m.group),
                                    gap(7),
                                    tag(
                                      levels[m.level],
                                      icon: Icons.eco_rounded,
                                      bg: line,
                                      fg: ink,
                                    ),
                                  ],
                                ),
                                gap(15),
                                title(m.title, 29),
                                gap(9),
                                Text(
                                  m.detail +
                                      (!m.rest &&
                                              widget.initial == null &&
                                              book.prefs.company > 1
                                          ? '\n${companyTips[book.prefs.company]}'
                                          : ''),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    height: 1.55,
                                    fontWeight: FontWeight.w500,
                                    color: sub,
                                  ),
                                ),
                                gap(18),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.schedule_rounded,
                                      size: 18,
                                      color: sub,
                                    ),
                                    gap(5),
                                    label(
                                      m.rest
                                          ? '약 ${m.minutes}분'
                                          : durationText(m.minutes),
                                    ),
                                    gap(24),
                                    const Icon(
                                      Icons.savings_outlined,
                                      size: 19,
                                      color: sub,
                                    ),
                                    gap(6),
                                    label(costText(m.cost)),
                                  ],
                                ),
                                gap(15),
                                const Divider(height: 1, color: line),
                                gap(15),
                                Wrap(
                                  spacing: 12,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    label('완료하면', 14, sub),
                                    label(
                                      '+${m.xp} EXP',
                                      16,
                                      green,
                                      FontWeight.bold,
                                    ),
                                    coin(m.nuts),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          gap(18),
                          action(
                            m.rest
                                ? '쉬었어요'
                                : active
                                ? '미션 마무리하기'
                                : '도전해볼까?',
                            active || m.rest
                                ? Icons.check_circle_outline_rounded
                                : Icons.flag_rounded,
                            busy ? null : proceed,
                          ),
                          gap(6),
                          TextButton.icon(
                            onPressed: busy
                                ? null
                                : active
                                ? () => Navigator.pop(context)
                                : reroll,
                            icon: Icon(
                              active
                                  ? Icons.arrow_back_rounded
                                  : Icons.refresh_rounded,
                            ),
                            label: label(
                              m.rest
                                  ? '다른 휴식 보기'
                                  : active
                                  ? '이전 화면으로'
                                  : '다시 뽑기',
                              16,
                              green,
                            ),
                          ),
                          if (m.rest)
                            label(
                              book.active == null
                                  ? '쉬어가기도 오늘의 미션으로 기록돼요.'
                                  : '진행 중인 도전은 그대로 이어갈 수 있어요.',
                              14,
                              sub,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
