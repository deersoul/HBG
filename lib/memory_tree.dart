import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'journal.dart';
import 'memory_oak.dart';
import 'records.dart';
import 'style.dart';
import 'card_image.dart';

/// Interleave both ends of the newest-first journal. Each entry occurs once.
List<Entry> branchOrder(List<Entry> entries) => [
  for (int i = 0; i < entries.length; i++)
    entries[i.isEven ? i ~/ 2 : entries.length - 1 - i ~/ 2],
];

Entry pickMemory(Journal book, math.Random random) {
  final entries = book.entries;
  final recent = book.viewedMemories
      .take(math.min(12, entries.length - 1))
      .toSet();
  final choices = entries.where((e) => !recent.contains(e.memoryKey)).toList();
  if (choices.isEmpty) return entries.last;
  // Two independent draws give older memories more chances without ruling out new ones.
  return choices[math.max(
    random.nextInt(choices.length),
    random.nextInt(choices.length),
  )];
}

int elapsedDays(DateTime time, DateTime now) => DateTime.utc(
  now.year,
  now.month,
  now.day,
).difference(DateTime.utc(time.year, time.month, time.day)).inDays;

String memoryNote(Entry e, {required bool first, required int days}) {
  final lines = first
      ? const [
          '이게 우리 첫 열매야. 처음 해 보겠다고 마음먹어 줘서 고마워.',
          '이날부터 우리 숲이 자랐어. 첫걸음을 내딛던 너에게 박수를 보내고 싶어.',
        ]
      : e.mission.rest
      ? const [
          '이날은 잠시 쉬어 갔네. 네 마음을 돌볼 시간을 내 줘서 고마워.',
          '쉬어 가던 날에도 열매가 열렸어. 너에게 필요한 쉼도 소중한 하루니까.',
          '가만히 멈춰 선 순간에도 네 안에 작은 그늘이 자라고 있었나 봐.',
        ]
      : e.photo != null
      ? const [
          '네가 눈길을 준 순간을 나도 볼 수 있어서 좋아.',
          '그날 네가 사진에 담아 두고 싶었던 건 어떤 마음이었을까?',
          '한 장의 사진 덕분에 그날이 우리 곁으로 다시 찾아왔네.',
        ]
      : days >= 30
      ? const [
          '이날부터 오늘까지 꽤 멀리 왔네. 그동안 걸어온 너를 토닥여 주고 싶어.',
          '그때의 너에게 지금의 네가 한마디 건넨다면 뭐라고 해 주고 싶어?',
          '한참 전의 하루가 이렇게 다시 안부를 묻네. 그때 너는 무슨 꿈을 꾸고 있었니?',
        ]
      : e.review.isNotEmpty
      ? const [
          '네가 남긴 말 한 줄에 그날의 온도가 담겨 있네.',
          '잊고 지나칠 수도 있었던 순간을 글로 붙잡아 뒀구나. 잘 간직할게.',
        ]
      : const [
          '이날의 작은 도전도 네 숲에 이렇게 예쁜 열매를 남겼어.',
          '한 걸음 내딛어 준 덕분에 우리 숲에 이야기가 하나 더 생겼네.',
          '다시 해 보고 싶어지는 순간이었니? 네가 좋아하는 걸 하나씩 알아 가는 게 난 기뻐.',
        ];
  return lines[(e.time.millisecondsSinceEpoch ~/ 1000 + e.id) % lines.length];
}

class MemoryTree extends StatefulWidget {
  final Journal book;
  final bool night;
  const MemoryTree(this.book, {super.key, this.night = false});
  @override
  State<MemoryTree> createState() => _MemoryTreeState();
}

class _MemoryTreeState extends State<MemoryTree> with TickerProviderStateMixin {
  Journal get book => widget.book;
  late bool night = widget.night;
  final random = math.Random();
  late final ordered = branchOrder(book.entries);
  int page = 0;
  late List<Entry> shown = ordered.take(12).toList();
  int falling = -1;
  late final breeze = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );
  late final drop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      breeze.stop();
    } else if (!breeze.isAnimating) {
      breeze.repeat();
    }
  }

  @override
  void dispose() {
    breeze.dispose();
    drop.dispose();
    super.dispose();
  }

  void more() {
    if (falling >= 0) return;
    setState(() {
      page = page + 12 >= ordered.length ? 0 : page + 12;
      // Fill a sparse final page from the beginning, then restart in order.
      shown = List.generate(12, (i) => ordered[(page + i) % ordered.length]);
    });
  }

  Future<void> open(Entry item, {bool surprise = false}) async {
    if (falling >= 0) return;
    int position = shown.indexOf(item);
    if (position < 0) {
      position = random.nextInt(shown.length);
      shown[position] = item;
    }
    setState(() => falling = position);
    if (!MediaQuery.disableAnimationsOf(context)) {
      drop.duration = Duration(milliseconds: surprise ? 950 : 560);
      try {
        await drop.forward(from: 0).orCancel;
      } on TickerCanceled {
        return;
      }
    }
    if (!mounted) return;
    if (ModalRoute.of(context)?.isCurrent == true) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => MemoryDetail(book, item)),
      );
    }
    if (mounted) {
      drop.reset();
      setState(() => falling = -1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = ordered.length, stage = book.treeStage;
    final next = stage == Journal.growthAt.length - 1
        ? null
        : Journal.growthAt[stage + 1];
    final locked = falling >= 0;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                bar(
                  '추억나무',
                  back: () => Navigator.pop(context),
                  right: IconButton(
                    tooltip: night ? '낮으로 보기' : '밤으로 보기',
                    onPressed: locked
                        ? null
                        : () => setState(() => night = !night),
                    icon: Icon(
                      night ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                      color: green,
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: label(
                                  '${stage + 1}단계  ·  ${growthNames[stage]}',
                                  16,
                                  green,
                                  FontWeight.bold,
                                ),
                              ),
                              tag('열매 $count개', icon: Icons.spa_rounded),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: AspectRatio(
                              aspectRatio: .9,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  RepaintBoundary(
                                    child: Image.asset(
                                      'assets/meadow.png',
                                      fit: BoxFit.cover,
                                      excludeFromSemantics: true,
                                      color: night
                                          ? const Color(0xd50b2052)
                                          : null,
                                      colorBlendMode: BlendMode.srcATop,
                                    ),
                                  ),
                                  Positioned.fill(
                                    bottom: 28,
                                    left: 4,
                                    right: 4,
                                    child: AnimatedBuilder(
                                      animation: Listenable.merge([
                                        breeze,
                                        drop,
                                      ]),
                                      builder: (_, _) => MemoryOak(
                                        stage: stage,
                                        fruit: shown,
                                        night: night,
                                        phase: breeze.value * math.pi * 2,
                                        drop: drop.value,
                                        falling: falling,
                                        onFruit: locked
                                            ? null
                                            : (i) => open(shown[i]),
                                      ),
                                    ),
                                  ),
                                  Align(
                                    alignment: Alignment.bottomCenter,
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: const Color(0xd920412d),
                                          borderRadius: BorderRadius.circular(
                                            22,
                                          ),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 6,
                                          ),
                                          child: label(
                                            count == 0
                                                ? '첫 열매를 기다리고 있어요'
                                                : '열매를 눌러 그날을 만나 보세요',
                                            13,
                                            Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
                          child: Column(
                            children: [
                              if (next != null) ...[
                                Row(
                                  children: [
                                    Expanded(
                                      child: label(
                                        '다음 성장까지 ${next - count}개',
                                        15,
                                      ),
                                    ),
                                    label('$count / $next', 14, green),
                                  ],
                                ),
                                gap(9),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: count / next,
                                    minHeight: 6,
                                    color: green,
                                    backgroundColor: line,
                                  ),
                                ),
                              ] else
                                label('모든 단계를 지나도 추억은 계속 열려요.', 15, green),
                              gap(18),
                              if (count == 0)
                                paper(
                                  Column(
                                    children: [
                                      title('첫 추억은 어떤 날일까요?', 19),
                                      gap(8),
                                      label(
                                        '미션을 마치면 열매가 하나씩 열려요.\n잠깐 쉬어 간 날도, 사진이 없는 날도요.',
                                        15,
                                        sub,
                                      ),
                                    ],
                                  ),
                                )
                              else ...[
                                action(
                                  '추억 하나 꺼내볼까?',
                                  Icons.auto_awesome_rounded,
                                  locked
                                      ? null
                                      : () => open(
                                          pickMemory(book, random),
                                          surprise: true,
                                        ),
                                ),
                                gap(6),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  children: [
                                    if (count > 12)
                                      TextButton.icon(
                                        onPressed: locked ? null : more,
                                        icon: const Icon(
                                          Icons.refresh_rounded,
                                          size: 19,
                                        ),
                                        label: const Text('다른 열매 보기'),
                                      ),
                                    TextButton.icon(
                                      onPressed: locked
                                          ? null
                                          : () => Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => _Archive(book),
                                              ),
                                            ),
                                      icon: const Icon(
                                        Icons.collections_bookmark_outlined,
                                        size: 19,
                                      ),
                                      label: const Text('전체 · 간직한 추억'),
                                    ),
                                  ],
                                ),
                              ],
                              gap(4),
                              TextButton.icon(
                                onPressed: locked
                                    ? null
                                    : () => _guide(context, stage),
                                icon: const Icon(
                                  Icons.info_outline_rounded,
                                  size: 17,
                                ),
                                label: label('열매와 성장 단계', 14, sub),
                              ),
                            ],
                          ),
                        ),
                      ],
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
}

void _guide(BuildContext context, int stage) {
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title('열매와 성장 단계', 22),
            gap(12),
            label('사진을 담으면 반짝임이, 후기를 쓰면 잎사귀가 생겨요. 열매를 꺼내도 사라지지 않아요.', 15, sub),
            gap(12),
            for (final group in const [
              '인간관계 · 선행',
              '음식 · 엉뚱한 도전',
              '창의력 · 자기계발',
              '산책 · 건강 · 탐험',
              '사진 · 생활',
              '힐링 · 쉬어가기',
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 16,
                      color: fruitColor(group.split(' ').first),
                    ),
                    gap(10),
                    label(group),
                  ],
                ),
              ),
            const Divider(height: 28),
            label('새 단계에 도달하면 도토리 ${Journal.growthBonus}개를 받아요.', 15, sub),
            gap(10),
            for (final (i, name) in growthNames.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(
                      i <= stage
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      size: 18,
                      color: i <= stage ? green : sub,
                    ),
                    gap(9),
                    Expanded(child: label(name, 15, i == stage ? green : ink)),
                    label('${Journal.growthAt[i]}개', 14, sub),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _Archive extends StatefulWidget {
  final Journal book;
  const _Archive(this.book);
  @override
  State<_Archive> createState() => _ArchiveState();
}

class _ArchiveState extends State<_Archive> {
  bool saved = false;
  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final values = saved
        ? book.entries
              .where((e) => book.keepsakes.contains(e.memoryKey))
              .toList()
        : book.entries;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 570),
            child: Column(
              children: [
                bar('나의 추억', back: () => Navigator.pop(context)),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final mode in [false, true])
                      ChoiceChip(
                        selected: saved == mode,
                        showCheckmark: false,
                        selectedColor: lime,
                        onSelected: (_) => setState(() => saved = mode),
                        label: Text(
                          mode
                              ? '간직한 추억 ${book.keepsakes.length}'
                              : '전체 ${book.entries.length}',
                        ),
                      ),
                  ],
                ),
                Expanded(
                  child: values.isEmpty
                      ? Center(child: label('추억 카드에서 하트를 눌러 간직해 보세요.', 15, sub))
                      : EntryList(
                          book,
                          values,
                          key: ValueKey(saved),
                          onOpen: (item) async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MemoryDetail(book, item),
                              ),
                            );
                            if (mounted) setState(() {});
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MemoryDetail extends StatefulWidget {
  final Journal book;
  final Entry entry;
  const MemoryDetail(this.book, this.entry, {super.key});
  @override
  State<MemoryDetail> createState() => _MemoryDetailState();
}

class _MemoryDetailState extends State<MemoryDetail> {
  final card = GlobalKey();
  Entry get entry => widget.entry;
  Journal get book => widget.book;
  bool busy = false;
  bool loading = false;
  ImageProvider? photo;
  late final days = elapsedDays(entry.time, DateTime.now());
  late final note = memoryNote(
    entry,
    first: identical(book.entries.last, entry),
    days: days,
  );
  @override
  void initState() {
    super.initState();
    book.remember(entry).catchError((Object _) {
      notify('최근 본 추억을 저장하지 못했어요.');
    });
    if (entry.photo != null) {
      loading = true;
      loadPhoto();
    }
  }

  Future<void> loadPhoto() async {
    try {
      final data = await book.bytes(entry.photo!);
      if (!mounted) return;
      final provider = ResizeImage(MemoryImage(data), width: 1080);
      var broken = false;
      await precacheImage(provider, context, onError: (_, _) => broken = true);
      if (!broken) photo = provider;
    } catch (_) {
      // The review and mission remain accessible if the original file is missing.
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void notify(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> act({bool share = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (share) {
        await exportCard(card, share: true);
      } else {
        await book.remember(entry, toggle: true);
      }
    } catch (_) {
      notify(share ? '공유 화면을 열지 못했어요.' : '추억을 간직하지 못했어요. 저장 공간을 확인해 주세요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = entry.mission;
    final saved = book.keepsakes.contains(entry.memoryKey);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                bar('그날의 추억', back: () => Navigator.pop(context)),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: RepaintBoundary(
                      key: card,
                      child: ColoredBox(
                        color: cream,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: paper(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    label(dateLabel(entry.time), 15, green),
                                    tag(
                                      days < 0
                                          ? '그날'
                                          : days == 0
                                          ? '오늘'
                                          : days == 1
                                          ? '어제'
                                          : '$days일 전',
                                    ),
                                  ],
                                ),
                                gap(14),
                                if (loading)
                                  const Center(child: LinearProgressIndicator())
                                else if (photo != null)
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxHeight: 430,
                                      ),
                                      child: Center(
                                        heightFactor: 1,
                                        child: Image(
                                          image: photo!,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  SizedBox(
                                    height: 138,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Positioned.fill(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            child: art(
                                              'meadow',
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                        Positioned.fill(
                                          top: 6,
                                          bottom: 4,
                                          child: MemoryOak(
                                            stage: 3,
                                            fruit: [entry],
                                            night: false,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                gap(16),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.circle,
                                      size: 13,
                                      color: fruitColor(m.group),
                                    ),
                                    gap(7),
                                    label(m.rest ? '쉬어가기' : m.group, 14, sub),
                                  ],
                                ),
                                gap(6),
                                label(m.title, 22, ink, FontWeight.bold),
                                gap(10),
                                Text(
                                  entry.review.isEmpty
                                      ? m.detail
                                      : entry.review,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    height: 1.55,
                                    color: ink,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                gap(20),
                                const Divider(height: 1, color: line),
                                gap(15),
                                label('해봄이의 한마디', 14, green, FontWeight.bold),
                                gap(6),
                                label(note, 16, ink, FontWeight.w500),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    children: [
                      TextButton.icon(
                        onPressed: busy ? null : () => act(),
                        icon: Icon(
                          saved ? Icons.favorite : Icons.favorite_outline,
                          color: saved ? const Color(0xffe35143) : green,
                        ),
                        label: Text(saved ? '간직하기 해제' : '간직하기'),
                      ),
                      if (!book.browser)
                        TextButton.icon(
                          onPressed: busy || loading
                              ? null
                              : () => act(share: true),
                          icon: const Icon(Icons.share_outlined),
                          label: const Text('공유하기'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
