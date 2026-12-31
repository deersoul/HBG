import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'journal.dart';

const growthNames = [
  '작은 묘목',
  '어린 나무',
  '가지가 뻗은 나무',
  '풍성한 나무',
  '반딧불이 나무',
  '아름드리나무',
  '황금빛 나무',
  '신비로운 추억나무',
];

Color fruitColor(String group) => switch (group) {
  '인간관계' || '선행' => const Color(0xffc56450),
  '음식' || '엉뚱한 도전' => const Color(0xffdc9059),
  '창의력' || '자기계발' => const Color(0xffe2b652),
  '산책' || '건강' || '탐험' => const Color(0xffacba61),
  '사진' || '생활' => const Color(0xff7194a8),
  _ => const Color(0xffa27c91),
};

// Canopy coordinates are local to the four sprites, in a 1x1 canvas.
const _sprout = [Offset(.32, .37), Offset(.68, .34)];
const _young = [
  Offset(.32, .42),
  Offset(.65, .45),
  Offset(.46, .22),
  Offset(.22, .60),
  Offset(.81, .54),
  Offset(.64, .25),
  Offset(.16, .40),
  Offset(.47, .56),
  Offset(.80, .36),
];
const _oak = [
  Offset(.38, .305),
  Offset(.59, .36),
  Offset(.28, .51),
  Offset(.72, .49),
  Offset(.50, .115),
  Offset(.165, .355),
  Offset(.84, .32),
  Offset(.48, .55),
  Offset(.286, .155),
  Offset(.676, .19),
  Offset(.097, .54),
  Offset(.89, .515),
];

class MemoryOak extends StatelessWidget {
  final int stage;
  final List<Entry> fruit;
  final bool night, miniature;
  final double phase, drop;
  final int falling;
  final ValueChanged<int>? onFruit;
  const MemoryOak({
    super.key,
    required this.stage,
    required this.fruit,
    required this.night,
    this.phase = 0,
    this.falling = -1,
    this.drop = 0,
    this.onFruit,
    this.miniature = false,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, b) {
      final width = b.maxWidth;
      final height = b.maxHeight;
      final sprite = stage == 0
          ? 0
          : stage < 3
          ? 1
          : stage < 6
          ? 2
          : 3;
      final spots = sprite == 0
          ? _sprout
          : sprite == 1 && fruit.length <= 9
          ? _young
          : _oak;
      final scale = (miniature
          ? [.67, .85, .91, .95, .96, 1.0, .98, 1.0]
          : [.61, .83, .94, .92, .95, 1.0, .97, 1.0])[stage];
      final side = math.min(width, height) * scale;
      final x = (width - side) / 2, y = height - side;
      final diameter = miniature
          ? side * .152
          : (side * .099).clamp(25.0, 40.0);
      final hit = miniature ? diameter : math.max(44.0, diameter * 1.24);
      final shake = math.sin(drop * math.pi * 6) * (1 - drop) * .045;
      final sway = math.sin(phase) * .009 + shake;
      final angle = Alignment.bottomCenter;
      Widget spot(int i, {bool loose = false}) {
        final item = fruit[i];
        final p = spots[i];
        final fall = loose
            ? Curves.easeIn.transform(((drop - .22) / .78).clamp(0.0, 1.0))
            : 0.0;
        final dx = (0.5 - p.dx) * side * fall;
        final dy = (.91 - p.dy) * side * fall;
        final berry = CustomPaint(
          painter: _Berry(
            fruitColor(item.mission.group),
            item.photo != null,
            item.review.isNotEmpty,
            night,
            phase + i * 1.73,
          ),
        );
        return Positioned(
          left: x + side * p.dx - hit / 2 + dx,
          top: y + side * p.dy - hit / 2 + dy,
          width: hit,
          height: hit,
          child: Semantics(
            label: miniature ? null : '추억 열매 ${i + 1}, ${item.mission.title}',
            button: !miniature,
            child: GestureDetector(
              key: miniature ? null : ValueKey('fruit-$i'),
              behavior: HitTestBehavior.opaque,
              onTap: onFruit == null ? null : () => onFruit!(i),
              child: Center(
                child: Transform.rotate(
                  angle: loose ? fall * 2 : .07 * math.sin(phase * 2 + i),
                  child: SizedBox.square(dimension: diameter, child: berry),
                ),
              ),
            ),
          ),
        );
      }

      return Stack(
        clipBehavior: Clip.none,
        children: [
          Transform.rotate(
            angle: sway,
            alignment: angle,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: x,
                  top: y,
                  width: side,
                  height: side,
                  child: RepaintBoundary(child: _Sprite(sprite, night)),
                ),
                if (stage >= 4 || night)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(painter: _Lights(phase, stage, night)),
                    ),
                  ),
                for (int i = 0; i < math.min(spots.length, fruit.length); i++)
                  if (i != falling) spot(i),
              ],
            ),
          ),
          if (falling >= 0 && falling < fruit.length)
            spot(falling, loose: true),
        ],
      );
    },
  );
}

// Use the source atlas directly. Transparent gutters separate each tree.
class _Sprite extends StatelessWidget {
  final int index;
  final bool night;
  const _Sprite(this.index, this.night);
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final src = const [
        Rect.fromLTWH(.125, .213, .246, .225),
        Rect.fromLTWH(.535, .006, .43, .44),
        Rect.fromLTWH(0, .457, .5, .526),
        Rect.fromLTWH(.5, .457, .5, .526),
      ][index];
      final w = box.maxWidth / src.width, h = box.maxHeight / src.height;
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: -src.left * w,
            top: -src.top * h,
            width: w,
            height: h,
            child: Image.asset(
              'assets/memory-oak.png',
              fit: BoxFit.fill,
              excludeFromSemantics: true,
              color: night ? const Color(0x9917336a) : null,
              colorBlendMode: BlendMode.srcATop,
            ),
          ),
        ],
      );
    },
  );
}

class _Berry extends CustomPainter {
  final Color color;
  final bool photo, leaf, night;
  final double t;
  const _Berry(this.color, this.photo, this.leaf, this.night, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width;
    canvas.scale(d / 40);
    const center = Offset(20, 22);
    final paint = Paint();
    final body = Path()
      ..moveTo(20, 8)
      ..cubicTo(10, 4, 3, 11, 4, 21)
      ..cubicTo(5, 31, 13, 39, 20, 36)
      ..cubicTo(28, 39, 36, 30, 36, 20)
      ..cubicTo(36, 11, 30, 5, 20, 8)
      ..close();
    canvas.drawPath(
      body.shift(const Offset(.6, 2)),
      paint..color = const Color(0x52332212),
    );
    canvas.drawPath(
      Path()
        ..moveTo(20, 10)
        ..quadraticBezierTo(21, 4, 18, 0),
      paint
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3
        ..color = const Color(0xff694527),
    );
    if (leaf) {
      final path = Path()
        ..moveTo(20, 8)
        ..quadraticBezierTo(22, -2, 35, 0)
        ..quadraticBezierTo(32, 10, 20, 8);
      canvas.drawPath(
        path,
        paint
          ..strokeWidth = 2.6
          ..color = const Color(0xff375728),
      );
      canvas.drawPath(
        path,
        paint
          ..style = PaintingStyle.fill
          ..color = const Color(0xff97b44e),
      );
    }
    final base = night
        ? Color.lerp(color, const Color(0xff434666), .22)!
        : color;
    final dark = Color.lerp(base, const Color(0xff573320), .39)!;
    canvas.drawPath(
      body,
      paint
        ..style = PaintingStyle.fill
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.47),
          radius: .83,
          colors: [Color.lerp(base, const Color(0xffffe1ac), .43)!, base, dark],
          stops: const [0, .52, 1],
        ).createShader(Rect.fromCircle(center: center, radius: 16)),
    );
    canvas.drawPath(
      body,
      paint
        ..shader = null
        ..style = PaintingStyle.stroke
        ..strokeWidth = .9
        ..color = const Color(0x7046331d),
    );
    paint
      ..style = PaintingStyle.fill
      ..color = const Color(0x62ffe7b8);
    for (final p in const [
      Offset(10, 17),
      Offset(12, 14),
      Offset(15, 16),
      Offset(29, 21),
      Offset(27, 24),
    ]) {
      canvas.drawCircle(p, .77, paint);
    }
    if (photo) {
      canvas.save();
      canvas.translate(33, 9);
      canvas.scale(.73 + .12 * math.cos(t * 3));
      canvas.drawPath(
        Path()
          ..moveTo(0, -9)
          ..lineTo(2, -2)
          ..lineTo(8, 0)
          ..lineTo(2, 2)
          ..lineTo(0, 9)
          ..lineTo(-2, 2)
          ..lineTo(-8, 0)
          ..lineTo(-2, -2)
          ..close(),
        paint..color = const Color(0xffffedb8),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Berry old) =>
      color != old.color ||
      photo != old.photo ||
      leaf != old.leaf ||
      night != old.night ||
      (photo && t != old.t);
}

class _Lights extends CustomPainter {
  final double t;
  final int stage;
  final bool night;
  const _Lights(this.t, this.stage, this.night);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (
      int i = 0;
      i <
          (stage == 7
              ? 42
              : stage >= 4
              ? 20
              : 7);
      i++
    ) {
      final a = i * 2.4;
      final f = .5 + .5 * math.sin(t * 2 + 3 * a);
      final loc = Offset(
        size.width * (.5 + .44 * math.cos(a) + .025 * math.sin(t + a)),
        size.height *
            (.5 + .4 * math.sin(a * 1.4) + .035 * math.sin(t * 2 + i)),
      );
      final r = size.width * (.014 + .017 * f);
      final c = stage == 7 && i.isEven
          ? const Color(0xff91fffa)
          : const Color(0xffffe866);
      canvas.drawCircle(
        loc,
        r,
        paint
          ..shader = RadialGradient(
            colors: [
              c.withValues(alpha: .52 * f),
              c.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: loc, radius: r)),
      );
      canvas.drawCircle(
        loc,
        r * .18,
        paint
          ..shader = null
          ..color = Colors.white.withValues(alpha: f),
      );
    }
  }

  @override
  bool shouldRepaint(_Lights old) =>
      old.t != t || old.stage != stage || old.night != night;
}
