import 'package:flutter/material.dart';
import 'forest_items.dart';
import 'journal.dart';
import 'style.dart';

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

  bool moving = false;
  int? origin;

  void select(int id) {
    moving = false;
    origin = null;
    selected = id;
  }

  Future<void> place(int i) async {
    if (busy || preview) return;
    final old = book.plots[i];
    final host = ScaffoldMessenger.of(context);
    final from = origin;
    if (moving) {
      if (from == null || i == from) {
        if (old != 0) setState(() => origin = from == null ? i : null);
        return;
      }
    } else {
      if (old == selected) return;
      if (book.balance + Journal.prices[old] < Journal.prices[selected]) {
        host.clearSnackBars();
        host.showSnackBar(
          const SnackBar(content: Text('도토리가 부족해요. 미션을 완료하고 도토리를 모아 보세요.')),
        );
        return;
      }
    }
    busy = true;
    try {
      if (from != null) {
        await book.moveDecoration(from, i);
      } else {
        await book.decorate(i, selected);
      }
      if (mounted) setState(() => origin = null);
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
    final items = forestGroups[group].$2;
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
                    origin: origin,
                    place: place,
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
                onPressed: () => setState(() {
                  preview = !preview;
                  select(selected);
                }),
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
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            label('숲 꾸미기', 19, ink, FontWeight.bold),
                            gap(8),
                            label(
                              '${book.plots.where((id) => id != 0).length} / ${Journal.plotCount}',
                              13,
                              sub,
                            ),
                          ],
                        ),
                      ),
                    ),
                    _editAction('이동', Icons.open_with_rounded, moving, () {
                      origin = null;
                      moving = !moving;
                      if (selected == 0) selected = items.first;
                    }),
                    _editAction('비우기', Icons.undo_rounded, selected == 0, () {
                      select(selected == 0 ? items.first : 0);
                    }),
                  ],
                ),
                if (moving)
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: mint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: label(
                        origin == null
                            ? '옮길 장식을 눌러 주세요. 이동은 무료예요.'
                            : '빈칸에 놓거나 다른 장식과 자리를 바꿔 보세요.',
                        14,
                        green,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    for (final (index, category) in forestGroups.indexed)
                      Expanded(
                        flex: const [13, 17, 10, 10, 12, 10][index],
                        child: Semantics(
                          selected: group == index,
                          button: true,
                          child: InkWell(
                            onTap: () => setState(() {
                              group = index;
                              select(category.$2.first);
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
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: label(
                                  category.$1,
                                  14,
                                  group == index ? green : sub,
                                  group == index
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                for (int start = 0; start < items.length; start += 4) ...[
                  gap(8),
                  Row(
                    children: [
                      for (final id in items.skip(start).take(4))
                        Expanded(child: _card(id)),
                    ],
                  ),
                ],
                gap(8),
                if (!moving)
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

  Widget _editAction(
    String text,
    IconData icon,
    bool active,
    VoidCallback onTap,
  ) => Semantics(
    selected: active,
    child: TextButton.icon(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: const Size(0, 40),
        backgroundColor: active ? mint : null,
        foregroundColor: active ? green : sub,
      ),
      onPressed: () => setState(onTap),
      icon: Icon(icon, size: 17),
      label: Text(text),
    ),
  );

  Widget _card(int id) {
    final active = !moving && selected == id;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Semantics(
        selected: active,
        button: true,
        child: InkWell(
          onTap: () => setState(() => select(id)),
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
                  child: label(forestItems[id].name, 14, active ? green : ink),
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
  if (id >= 13) {
    final pets = id >= 25;
    final cols = pets ? 2 : 4, rows = pets ? 2 : 3;
    final cell = id - (pets ? 25 : 13);
    return ClipRect(
      child: FractionallySizedBox(
        widthFactor: cols.toDouble(),
        heightFactor: rows.toDouble(),
        alignment: Alignment(
          2 * (cell % cols) / (cols - 1) - 1,
          2 * (cell ~/ cols) / (rows - 1) - 1,
        ),
        child: art(pets ? 'pets' : 'garden', fit: BoxFit.fill),
      ),
    );
  }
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
    required this.origin,
  });
  final Journal book;
  final bool dusk, preview;
  final ValueChanged<int> place;
  final int? origin;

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
          if (book.level >= 3)
            Positioned(
              left: w * .553,
              top: h * .154,
              width: w * .14,
              height: h * .118,
              child: Semantics(label: '해봄이', image: true, child: art('haebom')),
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
                  selected: origin == i,
                  label:
                      '${i + 1}번 칸, ${book.plots[i] == 0 ? '빈칸' : forestItems[book.plots[i]].name}',
                  child: GestureDetector(
                    key: ValueKey('plot-$i'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => place(i),
                    child: origin == i
                        ? Container(
                            decoration: BoxDecoration(
                              color: green.withValues(alpha: .75),
                            ),
                            child: const Icon(
                              Icons.open_with_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          )
                        : book.plots[i] != 0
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
    final item = forestItems[id];
    final glow = item.glowY;
    final size = width * item.scale;
    return Positioned.fromRect(
      rect: Rect.fromCenter(
        center: anchor.translate(0, -size * item.lift),
        width: size,
        height: size,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: dusk && glow == null
                ? ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Color(0x60142765),
                      BlendMode.srcATop,
                    ),
                    child: _sprite(id),
                  )
                : _sprite(id),
          ),
          if (glow != null)
            Positioned.fromRect(
              rect: Rect.fromCenter(
                center: Offset(size * .5, size * glow),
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
