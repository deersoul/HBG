import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'journal.dart';
import 'style.dart';

Widget photoView(
  Future<Uint8List> data, {
  bool full = false,
  double height = 215,
}) => FutureBuilder<Uint8List>(
  future: data,
  builder: (context, snapshot) {
    if (snapshot.hasError) return label('사진을 열 수 없어요.');
    if (!snapshot.hasData) {
      return SizedBox(
        height: height,
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Image.memory(
        snapshot.data!,
        height: full ? null : height,
        width: double.infinity,
        fit: full ? BoxFit.contain : BoxFit.cover,
        cacheWidth: full ? 1440 : 1080,
        errorBuilder: (_, _, _) => label('사진을 열 수 없어요.'),
      ),
    );
  },
);

class Review extends StatefulWidget {
  const Review(this.book, {this.restId, super.key});
  final Journal book;
  final int? restId;
  @override
  State<Review> createState() => _ReviewState();
}

class _ReviewState extends State<Review> {
  final controller = TextEditingController();
  final picker = ImagePicker();
  XFile? file;
  late final mission = missions[widget.restId ?? widget.book.active!];
  bool busy = false;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void error(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> choose() async {
    FocusScope.of(context).unfocus();
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: label('사진 촬영', 17),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: label('앨범에서 선택', 17),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (src == null || !mounted) return;
    try {
      final picked = await picker.pickImage(
        source: src,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 90,
      );
      if (mounted && picked != null) setState(() => file = picked);
    } catch (_) {
      error('사진을 가져오지 못했어요. 다시 선택해 주세요.');
    }
  }

  Future<void> save() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await widget.book.finish(controller.text, file, restId: widget.restId);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      error('기록을 저장하지 못했어요. 기기 저장 공간을 확인해 주세요.');
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            bar(
              '오늘의 순간',
              back: () {
                if (!busy) Navigator.pop(context);
              },
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
                    children: [
                      paper(
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: art('haebom', width: 65),
                            ),
                            gap(14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  label(dateLabel(DateTime.now()), 14, sub),
                                  gap(4),
                                  label(
                                    mission.title,
                                    20,
                                    ink,
                                    FontWeight.bold,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(14),
                      ),
                      gap(24),
                      label('오늘의 사진', 18, ink, FontWeight.bold),
                      gap(10),
                      if (file == null)
                        Material(
                          color: mint,
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: busy ? null : choose,
                            child: SizedBox(
                              height: 164,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const CircleAvatar(
                                    radius: 26,
                                    backgroundColor: panel,
                                    child: Icon(
                                      Icons.add_a_photo_outlined,
                                      size: 25,
                                      color: green,
                                    ),
                                  ),
                                  gap(10),
                                  label('사진 추가하기', 16, green),
                                  gap(3),
                                  label('촬영하거나 앨범에서 고를 수 있어요', 13, sub),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        Stack(
                          children: [
                            GestureDetector(
                              onTap: busy ? null : choose,
                              child: photoView(file!.readAsBytes()),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: IconButton.filled(
                                tooltip: '사진 빼기',
                                onPressed: busy
                                    ? null
                                    : () => setState(() => file = null),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ),
                          ],
                        ),
                      gap(24),
                      label(
                        mission.rest ? '쉬고 난 마음' : '도전 후기',
                        18,
                        ink,
                        FontWeight.bold,
                      ),
                      gap(10),
                      TextField(
                        controller: controller,
                        enabled: !busy,
                        minLines: 3,
                        maxLines: 7,
                        maxLength: 500,
                        style: const TextStyle(fontSize: 16, height: 1.55),
                        decoration: InputDecoration(
                          hintText: mission.rest
                              ? '잠시 쉬어 보니 어땠나요?'
                              : '오늘 기억하고 싶은 순간이 있나요?',
                          hintStyle: const TextStyle(color: sub),
                          filled: true,
                          fillColor: panel,
                          contentPadding: const EdgeInsets.all(17),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(color: line),
                          ),
                        ),
                      ),
                      gap(6),
                      Center(child: label('사진과 후기를 건너뛰어도 보상은 같아요.', 14, sub)),
                      gap(14),
                      action(
                        '완료하고 보상 받기',
                        Icons.check_rounded,
                        busy ? null : save,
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
  );
}

class EntryList extends StatelessWidget {
  final Journal book;
  final List<Entry> values;
  final ValueChanged<Entry>? onOpen;
  const EntryList(this.book, this.values, {this.onOpen, super.key});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (values.isEmpty)
        Expanded(
          child: SingleChildScrollView(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  art('haebom', height: 82),
                  gap(22),
                  title('아직 도전 기록이 없어요', 20),
                  gap(8),
                  label('도전을 마치고 사진과 후기를 남겨 보세요.', 15, sub),
                ],
              ),
            ),
          ),
        )
      else
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: values.length,
            itemBuilder: (context, i) {
              final item = values[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: InkWell(
                  onTap: onOpen != null
                      ? () => onOpen!(item)
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => Scaffold(
                              body: SafeArea(
                                child: Column(
                                  children: [
                                    bar(
                                      '도전 돌아보기',
                                      back: () => Navigator.pop(ctx),
                                    ),
                                    Expanded(
                                      child: ListView(
                                        padding: const EdgeInsets.all(20),
                                        children: [card(ctx, item, true)],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                  child: card(context, item, false),
                ),
              );
            },
          ),
        ),
    ],
  );
  Widget card(BuildContext context, Entry item, bool full) => paper(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: label(dateLabel(item.time), 14, sub)),
            tag(item.mission.group),
          ],
        ),
        gap(10),
        label(item.mission.title, 21, ink, FontWeight.bold),
        if (full) ...[gap(8), label(item.mission.detail, 15, sub)],
        if (item.photo != null) ...[
          gap(15),
          if (full)
            photoView(book.bytes(item.photo!), full: true)
          else
            photoView(book.bytes(item.photo!)),
        ],
        if (item.review.isNotEmpty) ...[
          gap(16),
          Text(
            item.review,
            maxLines: full ? null : 4,
            overflow: full ? null : TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              height: 1.55,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        gap(16),
        const Divider(height: 1, color: line),
        gap(12),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 19,
                    color: green,
                  ),
                  gap(5),
                  label('도전 성공', 14, green),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  label('+${item.mission.xp} EXP', 14, green),
                  gap(8),
                  coin(item.mission.nuts),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
