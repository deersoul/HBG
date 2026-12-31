import 'package:flutter/material.dart';
import 'journal.dart';
import 'style.dart';

class Forest extends StatefulWidget {
  final Journal book;
  const Forest(this.book, {super.key});
  @override
  State<Forest> createState() => _ForestState();
}

class _ForestState extends State<Forest> {
  static const positions = [
    (.50, .35),
    (.34, .425),
    (.66, .425),
    (.18, .5),
    (.5, .5),
    (.82, .5),
    (.34, .575),
    (.66, .575),
    (.50, .65),
  ];
  static const items = ['', 'pines', 'tent', 'fire'];
  static const names = ['비우기', '소나무', '텐트', '모닥불'];
  int selected = 1;
  bool busy = false;
  Journal get book => widget.book;
  Future<void> place(int i) async {
    if (busy) return;
    final old = book.plots[i];
    if (old == selected) return;
    if (book.balance + Journal.prices[old] < Journal.prices[selected]) {
      ScaffoldMessenger.of(context).showSnackBar(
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('배치를 저장하지 못했어요.')));
      }
    } finally {
      busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final xp = book.xp;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          child: Row(
            children: [
              title('나의 숲', 26),
              gap(10),
              tag('Lv. ${book.level}'),
              const Spacer(),
              coin(book.balance),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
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
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: (MediaQuery.sizeOf(context).height * .48).clamp(
                285.0,
                520.0,
              ),
            ),
            child: AspectRatio(
              aspectRatio: .8,
              child: LayoutBuilder(
                builder: (ctx, b) {
                  final w = b.maxWidth, h = b.maxHeight;
                  return Stack(
                    children: [
                      Positioned.fill(child: art('isle', fit: BoxFit.fill)),
                      if (book.level >= 3)
                        Positioned(
                          left: w * .27,
                          top: h * .23,
                          child: art('haebom', width: w * .10),
                        ),
                      if (book.level >= 5)
                        Positioned(
                          left: w * .65,
                          top: h * .16,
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
                      for (final (i, p) in positions.indexed)
                        if (book.plots[i] != 0)
                          Positioned(
                            left: w * (p.$1 - .116),
                            top: h * p.$2 - w * .174,
                            width: w * .232,
                            height: w * .232,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              child: KeyedSubtree(
                                key: ValueKey(book.plots[i]),
                                child: art(items[book.plots[i]]),
                              ),
                            ),
                          )
                        else
                          Positioned(
                            left: w * p.$1 - 14,
                            top: h * p.$2 - 14,
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: const Color(0x9904130e),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xaaffffff),
                                ),
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                color: Colors.white,
                                size: 19,
                              ),
                            ),
                          ),
                      for (final (i, p) in positions.indexed)
                        Positioned(
                          left: w * p.$1 - 24,
                          top: h * p.$2 - 24,
                          width: 48,
                          height: 48,
                          child: Semantics(
                            button: true,
                            label:
                                '${i + 1}번 칸, ${book.plots[i] == 0 ? '빈칸' : names[book.plots[i]]}',
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => place(i),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            children: [
              Row(
                children: [
                  label('숲 꾸미기', 19, ink, FontWeight.bold),
                  const Spacer(),
                  label(
                    selected == 0 ? '회수하면 도토리를 돌려받아요' : '놓을 자리를 눌러 주세요',
                    13,
                    sub,
                  ),
                ],
              ),
              gap(12),
              Row(
                children: [
                  for (final i in [1, 2, 3, 0])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: InkWell(
                          onTap: () => setState(() => selected = i),
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: i == selected ? green : line,
                                width: 1.4,
                              ),
                              color: i == selected
                                  ? const Color(0xffe9ffb8)
                                  : panel,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              children: [
                                if (i == 0)
                                  const SizedBox(
                                    height: 46,
                                    child: Icon(Icons.undo_rounded, color: sub),
                                  )
                                else
                                  art(items[i], height: 46),
                                gap(3),
                                label(
                                  names[i],
                                  14,
                                  i == selected ? green : ink,
                                ),
                                label(
                                  i == 0 ? '회수' : '${Journal.prices[i]}개',
                                  12,
                                  i == 0 ? sub : const Color(0xff825115),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        gap(18),
      ],
    );
  }
}
