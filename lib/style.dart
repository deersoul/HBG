import 'package:flutter/material.dart';

const cream = Color(0xfff7f9f8),
    ink = Color(0xff142724),
    green = Color(0xff056849),
    sub = Color(0xff526760),
    mint = Color(0xffe4f5e8),
    lime = Color(0xffbef448),
    orange = Color(0xffbe490d),
    panel = Colors.white,
    line = Color(0xffdce6e1);
Widget gap(double size) => SizedBox(height: size, width: size);
Widget label(
  String text, [
  double size = 15,
  Color color = ink,
  FontWeight weight = FontWeight.w600,
]) => Text(
  text,
  style: TextStyle(
    fontSize: size,
    color: color,
    height: 1.4,
    letterSpacing: -.25,
    fontWeight: weight,
  ),
);
Widget title(String text, [double size = 28, Color color = ink]) => Text(
  text,
  textAlign: TextAlign.center,
  style: TextStyle(
    fontWeight: FontWeight.w700,
    fontSize: size,
    height: 1.16,
    letterSpacing: -1.2,
    color: color,
  ),
);
Widget art(
  String name, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.contain,
}) => Image.asset(
  'assets/$name.png',
  width: width,
  height: height,
  fit: fit,
  excludeFromSemantics: true,
);
Widget brand([double size = 28]) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Transform.rotate(
      angle: -.14,
      child: Icon(Icons.bolt, size: size * 1.26, color: green),
    ),
    Text(
      '해볼까',
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: -size * .08,
        height: 1.1,
        color: ink,
      ),
    ),
  ],
);
Widget tag(String text, {Color bg = mint, Color fg = green, IconData? icon}) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16, color: fg), gap(5)],
          label(text, 14, fg, FontWeight.bold),
        ],
      ),
    );
Widget action(String text, IconData icon, VoidCallback? tap) => SizedBox(
  width: double.infinity,
  child: FilledButton.icon(
    onPressed: tap,
    icon: Icon(icon, size: 24),
    label: label(text, 18, ink, FontWeight.bold),
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 58),
      backgroundColor: lime,
      foregroundColor: ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
);
Widget paper(
  Widget child, {
  double radius = 16,
  EdgeInsets padding = const EdgeInsets.all(20),
}) => Container(
  width: double.infinity,
  padding: padding,
  decoration: BoxDecoration(
    color: panel,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: line),
    boxShadow: const [
      BoxShadow(color: Color(0x0d81522d), offset: Offset(0, 5), blurRadius: 14),
    ],
  ),
  child: child,
);
Widget deer(double size) => Stack(
  alignment: Alignment.bottomCenter,
  children: [
    Container(
      width: size * .64,
      height: size * .085,
      decoration: const BoxDecoration(
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.all(Radius.elliptical(100, 14)),
        color: Color(0x354c4b13),
      ),
    ),
    Padding(
      padding: EdgeInsets.only(bottom: size * .025),
      child: art('haebom', width: size),
    ),
  ],
);
Widget vista(double height, {bool intro = false}) {
  if (intro) return Center(child: deer(height * .64));
  return SizedBox(
    height: height,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          top: 12,
          bottom: 10,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, Colors.white, Colors.transparent],
              stops: [0, .8, 1],
            ).createShader(r),
            child: art('street', fit: BoxFit.cover),
          ),
        ),
        Positioned(bottom: height * .085, child: deer(height * .61)),
      ],
    ),
  );
}

Widget bar(String heading, {Widget? right, VoidCallback? back}) => Padding(
  padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
  child: Row(
    children: [
      if (back != null)
        IconButton(
          tooltip: '돌아가기',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: back,
        )
      else
        gap(8),
      Expanded(
        child: Align(
          alignment: back == null ? Alignment.centerLeft : Alignment.center,
          child: title(heading, 25),
        ),
      ),
      right ?? gap(48),
    ],
  ),
);
Widget coin(int count) => Container(
  padding: const EdgeInsets.fromLTRB(10, 6, 13, 6),
  decoration: BoxDecoration(
    color: const Color(0xffffedc5),
    borderRadius: BorderRadius.circular(22),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Transform.rotate(
        angle: .42,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            const SizedBox(width: 20, height: 21),
            Positioned(
              top: 5,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: const Color(0xffdf8e2c),
                ),
              ),
            ),
            Positioned(
              top: 1,
              child: Container(
                width: 3,
                height: 6,
                color: const Color(0xff8b5025),
              ),
            ),
            Positioned(
              top: 4,
              child: Container(
                width: 18,
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: const Color(0xff895227),
                ),
              ),
            ),
          ],
        ),
      ),
      gap(5),
      label('$count', 16, const Color(0xff74471e), FontWeight.bold),
    ],
  ),
);
