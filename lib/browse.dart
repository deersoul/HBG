import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'journal.dart';
import 'letters.dart';
import 'style.dart';
import 'sound.dart';

void message(BuildContext context, String text) {
  final host = ScaffoldMessenger.of(context);
  host.clearSnackBars();
  host.showSnackBar(
    SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
  );
}

class Filters extends StatefulWidget {
  final Journal book;
  const Filters(this.book, {super.key});
  @override
  State<Filters> createState() => _FiltersState();
}

class _FiltersState extends State<Filters> {
  late Preferences p = Preferences.from(widget.book.prefs.toJson());
  Widget choose(
    String title,
    List<String> labels,
    int index,
    ValueChanged<int> select,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      label(title, 17, ink, FontWeight.bold),
      gap(8),
      Wrap(
        spacing: 7,
        runSpacing: 3,
        children: [
          for (final (i, text) in labels.indexed)
            ChoiceChip(
              showCheckmark: false,
              selectedColor: lime,
              label: Text(text),
              selected: i == index,
              onSelected: (_) => setState(() => select(i)),
            ),
        ],
      ),
      gap(17),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final n = widget.book.options(p).length;
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              bar(
                '도전 조건',
                back: () => Navigator.pop(context),
                right: TextButton(
                  onPressed: () => setState(() => p = Preferences()),
                  child: const Text('초기화'),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    choose(
                      '가능한 시간',
                      times.map(durationText).toList(),
                      times.indexOf(p.minutes),
                      (i) => p.minutes = times[i],
                    ),
                    choose(
                      '최대 예산',
                      costs.map(costText).toList(),
                      costs.indexOf(p.budget),
                      (i) => p.budget = costs[i],
                    ),
                    choose('장소', places, p.place, (i) => p.place = i),
                    choose(
                      '누구와 함께하나요?',
                      companions,
                      p.company,
                      (i) => p.company = i,
                    ),
                    choose(
                      '난이도',
                      ['전체', ...levels],
                      p.level + 1,
                      (i) => p.level = i - 1,
                    ),
                    label('관심 분야', 17, ink, FontWeight.bold),
                    gap(4),
                    label('선택하지 않으면 모든 분야에서 추천해요.', 14, sub),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final name in groups)
                          FilterChip(
                            selectedColor: lime,
                            selected: p.categories.contains(name),
                            label: Text(name),
                            onSelected: (v) => setState(() {
                              if (v) {
                                p.categories.add(name);
                              } else {
                                p.categories.remove(name);
                              }
                            }),
                          ),
                      ],
                    ),
                    gap(16),
                    choose(
                      '오늘의 기분에 맞는 미션 우선 추천',
                      moods,
                      p.mood,
                      (i) => p.mood = i,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                child: action(
                  n == 0 ? '조건을 조금 넓혀 주세요' : '$n개 미션에 적용하기',
                  Icons.check,
                  n == 0 ? null : () => Navigator.pop(context, p),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Library extends StatefulWidget {
  final Journal book;
  final Future<void> Function({int? id}) open;
  const Library(this.book, this.open, {super.key});
  @override
  State<Library> createState() => _LibraryState();
}

class _LibraryState extends State<Library> {
  String query = '', category = '전체';
  bool saved = false;
  final controller = ScrollController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void change(VoidCallback apply) {
    if (controller.hasClients) controller.jumpTo(0);
    setState(apply);
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final ids = [
      for (final (i, m) in missions.indexed)
        if ((!saved || book.favorites.contains(i)) &&
            (category == '전체' || category == m.group) &&
            (m.title.contains(query) || m.detail.contains(query)))
          i,
    ];
    return Column(
      children: [
        bar(
          '챌린지',
          right: FilterChip(
            showCheckmark: false,
            selected: saved,
            selectedColor: lime,
            avatar: Icon(
              saved ? Icons.favorite : Icons.favorite_border,
              size: 18,
            ),
            label: Text('찜 ${book.favorites.length}'),
            onSelected: (v) => change(() => saved = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: TextField(
            onChanged: (v) => change(() => query = v.trim()),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: '미션 제목이나 내용 검색',
              filled: true,
              fillColor: panel,
              border: OutlineInputBorder(
                borderSide: const BorderSide(color: line),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            children: [
              for (final group in ['전체', ...groups])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    showCheckmark: false,
                    selectedColor: lime,
                    label: Text(group),
                    selected: category == group,
                    onSelected: (_) => change(() => category = group),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Row(
            children: [
              label('미션 ${ids.length}개', 14, sub),
              const Spacer(),
              if (book.active != null)
                TextButton(
                  onPressed: () => widget.open(),
                  child: const Text('진행 중인 도전 열기'),
                ),
            ],
          ),
        ),
        if (ids.isEmpty)
          Expanded(
            child: Center(
              child: label(saved ? '하트로 미션을 찜해 보세요.' : '검색 결과가 없어요.', 16, sub),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              itemCount: ids.length,
              itemBuilder: (ctx, index) {
                final i = ids[index];
                final m = missions[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () => widget.open(id: i),
                    child: paper(
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                label(
                                  '${m.group}    ·    ${durationText(m.minutes)}    ·    ${costText(m.cost)}',
                                  13,
                                  green,
                                ),
                                gap(5),
                                label(m.title, 17),
                              ],
                            ),
                          ),
                          FavoriteButton(book, i, () => setState(() {})),
                        ],
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class FavoriteButton extends StatefulWidget {
  final Journal book;
  final int id;
  final VoidCallback? changed;
  const FavoriteButton(this.book, this.id, [this.changed, Key? key])
    : super(key: key);
  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final saved = widget.book.favorites.contains(widget.id);
    return IconButton(
      tooltip: saved ? '찜 해제' : '찜하기',
      icon: Icon(
        saved ? Icons.favorite : Icons.favorite_border,
        color: saved ? const Color(0xffe35143) : sub,
      ),
      onPressed: () async {
        if (busy) return;
        busy = true;
        try {
          await widget.book.favorite(widget.id);
          if (mounted) {
            setState(() {});
            widget.changed?.call();
          }
        } catch (_) {
          if (context.mounted) message(context, '찜을 저장하지 못했어요.');
        } finally {
          busy = false;
        }
      },
    );
  }
}

const _appVersion = '해볼까  1.4.2';
const _blog = 'https://blog.naver.com/deersoul6662';

Future<void> _openBlog(BuildContext context) async {
  try {
    if (await launchUrl(
      Uri.parse(_blog),
      mode: LaunchMode.externalApplication,
    )) {
      return;
    }
  } catch (_) {
    // The device may have no browser. Keep the address available to copy.
  }
  if (context.mounted) {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: label('블로그 주소를 복사해 주세요'),
        content: const SelectableText(_blog),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('닫기'),
          ),
        ],
      ),
    );
  }
}

Future<void> _developerInfo(BuildContext context) => showDialog<void>(
  context: context,
  builder: (ctx) => AlertDialog(
    scrollable: true,
    backgroundColor: panel,
    contentPadding: const EdgeInsets.fromLTRB(16, 28, 16, 8),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: art('developer-deer', width: 112),
        ),
        gap(16),
        title('개발자 사슴', 22),
        TextButton(
          onPressed: () => _openBlog(ctx),
          child: const Text(
            _blog,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: green,
              fontSize: 14,
              decoration: TextDecoration.underline,
              decorationColor: green,
            ),
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(ctx),
        child: label('닫기', 16, green),
      ),
    ],
  ),
);

Future<void> _privacyPolicy(BuildContext context) async {
  final policy = await DefaultAssetBundle.of(
    context,
  ).loadString('assets/privacy-policy.txt');
  if (!context.mounted) return;
  await Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (ctx) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              bar('개인정보처리방침', back: () => Navigator.pop(ctx)),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: SelectableText(
                      policy,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.65,
                        color: ink,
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
  );
}

Future<void> settings(BuildContext context, Journal book) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          Future<void> toggle(bool music, bool value) async {
            update(() {
              if (music) {
                book.music = value;
              } else {
                book.effects = value;
              }
            });
            Sound.instance.sync();
            if (!music && value) Sound.instance.cue('draw');
            try {
              await book.save();
            } catch (_) {
              if (context.mounted) message(context, '설정을 저장하지 못했어요.');
            }
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title('설정', 25),
                  gap(14),
                  SwitchListTile(
                    title: label('배경음악', 17),
                    secondary: const Icon(Icons.music_note_outlined),
                    value: book.music,
                    onChanged: (v) => toggle(true, v),
                  ),
                  SwitchListTile(
                    title: label('효과음', 17),
                    secondary: const Icon(Icons.volume_up_outlined),
                    value: book.effects,
                    onChanged: (v) => toggle(false, v),
                  ),
                  if (!book.browser)
                    ListTile(
                      leading: const Icon(Icons.mail_outline_rounded),
                      title: label('해봄이의 편지', 17),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => showLetters(ctx),
                    ),
                  ListTile(
                    leading: const Icon(Icons.code_rounded),
                    title: label('개발자 정보', 17),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _developerInfo(ctx),
                  ),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: label('개인정보처리방침', 17),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _privacyPolicy(ctx),
                  ),
                  const Divider(color: line),
                  gap(14),
                  label(_appVersion, 16),
                  gap(5),
                  label(
                    book.browser
                        ? '사진과 기록은 이 브라우저에만 저장돼요. 사이트 데이터를 지우면 기록도 사라져요.'
                        : '사진과 기록은 기기에만 저장돼요. 앱을 삭제하면 함께 지워져요.',
                    14,
                    sub,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
