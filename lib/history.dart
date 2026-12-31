import 'package:flutter/material.dart';
import 'journal.dart';
import 'style.dart';
import 'records.dart';

typedef Award = ({String title, String goal, IconData icon, bool earned});
List<Award> awards(Journal b) {
  final n = b.entries.length, days = b.bestStreak;
  int total(String category) =>
      b.entries.where((e) => e.mission.group == category).length;
  return [
    (title: '첫걸음', goal: '첫 도전 완료', icon: Icons.flag_rounded, earned: n > 0),
    (
      title: '작심삼일 돌파',
      goal: '4일 연속 성공',
      icon: Icons.local_fire_department,
      earned: days >= 4,
    ),
    (
      title: '일주일의 기적',
      goal: '7일 연속 성공',
      icon: Icons.star_rounded,
      earned: days >= 7,
    ),
    (
      title: '습관의 달인',
      goal: '30일 연속 성공',
      icon: Icons.calendar_month,
      earned: days >= 30,
    ),
    (
      title: '동네 사진작가',
      goal: '사진 미션 20회',
      icon: Icons.camera_alt,
      earned: total('사진') >= 20,
    ),
    (
      title: '미식 탐험가',
      goal: '음식 미션 20회',
      icon: Icons.restaurant,
      earned: total('음식') >= 20,
    ),
    (
      title: '모험가',
      goal: '모든 분야에서 성공',
      icon: Icons.explore,
      earned: groups.every((g) => total(g) > 0),
    ),
    (title: '백전백승', goal: '누적 100회', icon: Icons.diamond, earned: n >= 100),
    (
      title: '숲의 수호자',
      goal: '숲 레벨 30',
      icon: Icons.forest,
      earned: b.level >= 30,
    ),
    (
      title: '전설의 사슴',
      goal: '누적 365회',
      icon: Icons.emoji_events,
      earned: n >= 365,
    ),
  ];
}

class History extends StatelessWidget {
  final Journal book;
  const History(this.book, {super.key});
  @override
  Widget build(BuildContext context) {
    final medals = awards(book);
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          bar('도전 기록', right: tag('총 ${book.entries.length}개')),
          const TabBar(
            tabs: [
              Tab(text: '전체'),
              Tab(text: '달력'),
              Tab(text: '업적'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                EntryList(book, book.entries),
                Calendar(book),
                ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    label(
                      '지금까지 ${book.entries.length}번 도전했어요',
                      18,
                      ink,
                      FontWeight.bold,
                    ),
                    gap(4),
                    label(
                      '지금 ${book.streak}일 연속  ·  최고 ${book.bestStreak}일 연속',
                      14,
                      sub,
                    ),
                    gap(18),
                    label(
                      '획득한 배지   ${medals.where((a) => a.earned).length} / ${medals.length}',
                      18,
                    ),
                    gap(15),
                    for (final a in medals) ...[
                      paper(
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: a.earned ? lime : line,
                              child: Icon(a.icon, color: a.earned ? ink : sub),
                            ),
                            gap(14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  label(a.title, 17),
                                  label(a.goal, 14, sub),
                                ],
                              ),
                            ),
                            Icon(
                              a.earned
                                  ? Icons.check_circle
                                  : Icons.lock_outline,
                              color: a.earned ? green : sub,
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(14),
                      ),
                      gap(10),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class Calendar extends StatefulWidget {
  final Journal book;
  const Calendar(this.book, {super.key});
  @override
  State<Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<Calendar> {
  late DateTime day = widget.book.entries.firstOrNull?.time ?? DateTime.now();
  void move(int delta) =>
      setState(() => day = DateTime(day.year, day.month + delta));
  @override
  Widget build(BuildContext context) {
    final first = DateTime(day.year, day.month);
    final days = DateUtils.getDaysInMonth(day.year, day.month);
    final all = widget.book.entries.where(
      (e) => DateUtils.isSameMonth(e.time, day),
    );
    final completed = all.map((e) => e.time.day).toSet();
    final entries = all.where((e) => day.day == e.time.day).toList();
    final offset = first.weekday - 1;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        paper(
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: '지난달',
                    onPressed: () => move(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  label('${day.year}년 ${day.month}월', 18),
                  IconButton(
                    tooltip: '다음 달',
                    onPressed: () => move(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              Row(
                children: [
                  for (final d in '월화수목금토일'.split(''))
                    Expanded(child: Center(child: label(d, 13, sub))),
                ],
              ),
              gap(8),
              for (int w = 0; w < days + offset; w += 7)
                Row(
                  children: [
                    for (int i = w - offset + 1; i < w - offset + 8; i++)
                      Expanded(
                        child: i < 1 || i > days
                            ? const SizedBox()
                            : InkWell(
                                onTap: () => setState(
                                  () => day = DateTime(day.year, day.month, i),
                                ),
                                child: Container(
                                  height: 43,
                                  margin: const EdgeInsets.all(1),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    color: day.day == i
                                        ? lime
                                        : completed.contains(i)
                                        ? mint
                                        : null,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      label('$i', 14),
                                      if (completed.contains(i))
                                        const Icon(
                                          Icons.check_rounded,
                                          size: 12,
                                          color: green,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                      ),
                  ],
                ),
            ],
          ),
          padding: const EdgeInsets.all(10),
        ),
        gap(18),
        label('${day.month}월 ${day.day}일   ·   ${entries.length}개 완료', 17),
        gap(10),
        if (entries.isEmpty) label('이날은 저장된 도전이 없어요.', 15, sub),
        for (final e in entries) ...[
          EntryList(widget.book, entries).card(context, e, true),
          gap(14),
        ],
      ],
    );
  }
}
