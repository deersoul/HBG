import 'package:flutter/material.dart';
import 'journal.dart';
import 'memory_oak.dart';
import 'memory_tree.dart';
import 'style.dart';

const _names = [
  '비우기',
  '소나무',
  '텐트',
  '모닥불',
  '벚나무',
  '단풍나무',
  '꽃밭',
  '통나무 벤치',
  '연못',
  '버섯',
  '가로등',
  '전구 가랜드',
  '랜턴',
];
const _groups = [
  ('나무·꽃', [1, 4, 5, 6]),
  ('캠핑·소품', [2, 7, 8, 9]),
  ('조명', [10, 11, 12, 3]),
];

class Forest extends StatefulWidget {
  final Journal book;
  const Forest(this.book, {super.key});
  @override
  State<Forest> createState() => _ForestState();
}

class _ForestState extends State<Forest> {
  int group = 0, selected = 1;
  bool busy = false, dusk = false, preview = false;
  Journal get book => widget.book;

  Future<void> openTree() async {
    if (busy) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MemoryTree(book, night: dusk)),
    );
    if (mounted) setState(() {});
  }

  Future<void> place(int i) async {
    if (busy || preview) return;
    final old = book.plots[i];
    if (old == selected) return;
    final host = ScaffoldMessenger.of(context)..clearSnackBars();
    if (book.balance + Journal.prices[old] < Journal.prices[selected]) {
      host.showSnackBar(
        const SnackBar(content: Text('도토리가 부족해요. 미션을 완료하고 도토리를 모아 보세요.')),
      );
      return;
    }
    busy = true;
    try {
      await book.decorate(i, selected);
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        host.showSnackBar(const SnackBar(content: Text('배치를 저장하지 못했어요.')));
      }
    } finally {
      busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final xp = book.xp;
    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
          child: Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      title('나의 숲', 26),
                      gap(10),
                      tag('Lv. ${book.level}'),
                    ],
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: openTree,
                icon: const Icon(Icons.park_rounded, size: 18),
                label: label('추억나무', 14, green),
                style: TextButton.styleFrom(
                  backgroundColor: mint,
                  foregroundColor: green,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
              ),
              gap(8),
              coin(book.balance),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
          child: Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    minHeight: 6,
                    value: xp % 50 / 50,
                    backgroundColor: line,
                    color: green,
                  ),
                ),
              ),
              gap(14),
              label('${xp % 50} / 50 EXP', 13, green),
            ],
          ),
        ),
        Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: (MediaQuery.sizeOf(context).height * .445).clamp(
                    320.0,
                    520.0,
                  ),
                ),
                child: AspectRatio(
                  aspectRatio: .84,
                  child: _Island(
                    book: book,
                    dusk: dusk,
                    preview: preview,
                    place: place,
                    openTree: openTree,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 10,
              child: IconButton.filledTonal(
                tooltip: dusk ? '낮으로 보기' : '밤으로 보기',
                icon: Icon(
                  dusk ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                ),
                onPressed: () => setState(() => dusk = !dusk),
              ),
            ),
            Positioned(
              top: 0,
              right: 10,
              child: IconButton.filledTonal(
                tooltip: preview ? '편집하기' : '숲 감상하기',
                icon: Icon(
                  preview ? Icons.edit_rounded : Icons.visibility_outlined,
                ),
                onPressed: () => setState(() => preview = !preview),
              ),
            ),
          ],
        ),
        if (preview)
          Center(
            child: TextButton.icon(
              onPressed: () => setState(() => preview = false),
              icon: const Icon(Icons.edit_rounded),
              label: label('편집하기', 16, green),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Row(
                  children: [
                    label('숲 꾸미기', 19, ink, FontWeight.bold),
                    gap(8),
                    label(
                      '${book.plots.where((id) => id != 0).length} / ${Journal.plotCount}',
                      13,
                      sub,
                    ),
                    const Spacer(),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        backgroundColor: selected == 0 ? mint : null,
                        foregroundColor: selected == 0 ? green : sub,
                      ),
                      onPressed: () => setState(
                        () => selected = selected == 0
                            ? _groups[group].$2.first
                            : 0,
                      ),
                      icon: const Icon(Icons.undo_rounded, size: 18),
                      label: const Text('비우기'),
                    ),
                  ],
                ),
                Row(
                  children: [
                    for (final (index, category) in _groups.indexed)
                      Expanded(
                        child: Semantics(
                          selected: group == index,
                          button: true,
                          child: InkWell(
                            onTap: () => setState(() {
                              group = index;
                              selected = category.$2.first;
                            }),
                            child: Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: group == index ? green : line,
                                    width: 2,
                                  ),
                                ),
                              ),
                              child: label(
                                category.$1,
                                15,
                                group == index ? green : sub,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                gap(10),
                Row(
                  children: [
                    for (final id in _groups[group].$2)
                      Expanded(child: _card(id)),
                  ],
                ),
                gap(8),
                label(
                  selected == 0
                      ? '회수할 장식을 누르면 도토리를 돌려받아요'
                      : '장식을 선택한 뒤 놓을 칸을 눌러 주세요',
                  13,
                  sub,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _card(int id) {
    final active = selected == id;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Semantics(
        selected: active,
        button: true,
        child: InkWell(
          onTap: () => setState(() => selected = id),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: active ? green : line, width: 1.4),
              color: active ? const Color(0xffe9ffb8) : panel,
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 3),
            child: Column(
              children: [
                SizedBox.square(dimension: 44, child: _sprite(id)),
                gap(3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: label(_names[id], 14, active ? green : ink),
                ),
                label('${Journal.prices[id]}개', 12, const Color(0xff825115)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget _sprite(int id) {
  if (id < 4) return art(const ['', 'pines', 'tent', 'fire'][id]);
  final cell = id - 4;
  return ClipRect(
    child: FractionallySizedBox(
      widthFactor: 3,
      heightFactor: 3,
      alignment: Alignment((cell % 3) - 1.0, (cell ~/ 3) - 1.0),
      // Suppress the faint translucent matte between the atlas sprites.
      child: ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          1,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
          0,
          0,
          0,
          0,
          10,
          -2190,
        ]),
        child: art('woodland'),
      ),
    ),
  );
}

// The diamond clip is also the hit area. Adjacent rows overlap in screen
// coordinates, so rectangular tap targets would select the wrong tile.
class _Diamond extends CustomClipper<Path> {
  const _Diamond();
  @override
  Path getClip(Size s) => Path()
    ..moveTo(s.width / 2, 0)
    ..lineTo(s.width, s.height / 2)
    ..lineTo(s.width / 2, s.height)
    ..lineTo(0, s.height / 2)
    ..close();
  @override
  bool shouldReclip(_Diamond oldClipper) => false;
}

class _Island extends StatelessWidget {
  const _Island({
    required this.book,
    required this.dusk,
    required this.preview,
    required this.place,
    required this.openTree,
  });
  final VoidCallback openTree;
  final Journal book;
  final bool dusk, preview;
  final ValueChanged<int> place;

  // Paint the back rows first, with the nearest trees in front.
  static const n = Journal.side;
  static final _order = [
    for (int depth = 0; depth <= 2 * (n - 1); depth++)
      for (int row = 0; row < n; row++)
        if (depth - row >= 0 && depth - row < n) row * n + depth - row,
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = box.maxWidth, h = box.maxHeight;
      final dx = w * .475 / n, dy = h * .229 / n;
      Offset center(int i) {
        final row = i ~/ n, col = i % n;
        return Offset(
          w * .50 + (col - row) * dx,
          h * .507 + (col + row - n + 1) * dy,
        );
      }

      Widget tile(int i, Widget child) => Positioned.fromRect(
        rect: Rect.fromCenter(center: center(i), width: 2 * dx, height: 2 * dy),
        child: ClipPath(clipper: const _Diamond(), child: child),
      );
      final terrain = Stack(
        children: [
          Positioned.fill(child: art('isle', fit: BoxFit.fill)),
          // Reuse the grass texture from the middle of the original island.
          for (final i in _order)
            tile(
              i,
              OverflowBox(
                minWidth: w * .69,
                maxWidth: w * .69,
                minHeight: h * .69,
                maxHeight: h * .69,
                child: art('isle', fit: BoxFit.fill),
              ),
            ),
          if (!preview)
            for (final i in _order)
              tile(i, CustomPaint(painter: const _TileBorder())),
        ],
      );
      return Stack(
        children: [
          Positioned.fill(
            child: dusk
                ? ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Color(0x9912286a),
                      BlendMode.srcATop,
                    ),
                    child: terrain,
                  )
                : terrain,
          ),
          Positioned(
            left: w * .59,
            top: 0,
            width: w * .235,
            height: h * .177,
            child: Semantics(
              label: '호숫가 추억나무',
              container: true,
              excludeSemantics: true,
              button: true,
              child: GestureDetector(
                key: const ValueKey('forest-tree'),
                behavior: HitTestBehavior.opaque,
                onTap: openTree,
                child: IgnorePointer(
                  child: MemoryOak(
                    stage: book.treeStage,
                    fruit: book.entries.take(4).toList(),
                    night: dusk,
                    miniature: true,
                  ),
                ),
              ),
            ),
          ),
          if (book.level >= 3)
            Positioned(
              left: w * .553,
              top: h * .154,
              width: w * .14,
              height: h * .118,
              child: Semantics(
                container: true,
                label: '해봄이',
                image: true,
                child: art('haebom'),
              ),
            ),
          if (book.level >= 5)
            Positioned(
              left: w * .68,
              top: h * .15,
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.amberAccent,
                size: 22,
              ),
            ),
          if (book.level >= 10)
            Positioned(
              left: w * .12,
              top: h * .14,
              child: art('gift', width: w * .095),
            ),
          for (final i in _order)
            if (book.plots[i] != 0)
              _decoration(center(i), dx * 2, book.plots[i]),
          if (!preview)
            for (final i in _order)
              tile(
                i,
                Semantics(
                  button: true,
                  label:
                      '${i + 1}번 칸, ${book.plots[i] == 0 ? '빈칸' : _names[book.plots[i]]}',
                  child: GestureDetector(
                    key: ValueKey('plot-$i'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => place(i),
                    child: book.plots[i] != 0
                        ? null
                        : Center(
                            child: Container(
                              width: 21,
                              height: 21,
                              decoration: BoxDecoration(
                                color: const Color(0x830b3512),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xbaffffff),
                                ),
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
        ],
      );
    },
  );

  Widget _decoration(Offset anchor, double width, int id) {
    final light = id == 3 || id >= 10;
    final size =
        width *
        const [
          0.0,
          .97,
          .89,
          .8,
          .81,
          .81,
          .54,
          .67,
          .78,
          .53,
          .85,
          .9,
          .58,
        ][id];
    return Positioned.fromRect(
      rect: Rect.fromCenter(
        center: anchor.translate(0, -size * (id == 8 ? .08 : .25)),
        width: size,
        height: size,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: dusk && !light
                ? ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Color(0x60142765),
                      BlendMode.srcATop,
                    ),
                    child: _sprite(id),
                  )
                : _sprite(id),
          ),
          if (light)
            Positioned.fromRect(
              rect: Rect.fromCenter(
                center: Offset(
                  size * .5,
                  size *
                      (id == 10
                          ? .29
                          : id == 12
                          ? .58
                          : .42),
                ),
                width: size * 1.7,
                height: size * 1.7,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      const Color(
                        0xfffffacc,
                      ).withValues(alpha: dusk ? .66 : .34),
                      const Color(
                        0xffffb51f,
                      ).withValues(alpha: dusk ? .45 : .24),
                      const Color(0x00ff9710),
                    ],
                    stops: const [0, .28, 1],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TileBorder extends CustomPainter {
  const _TileBorder();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      const _Diamond().getClip(size),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0x99edfa8e),
    );
  }

  @override
  bool shouldRepaint(_TileBorder oldDelegate) => false;
}
