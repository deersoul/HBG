import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

Future<bool> exportCard(GlobalKey card, {required bool share}) async {
  await WidgetsBinding.instance.endOfFrame;
  final boundary =
      card.currentContext?.findRenderObject() as RenderRepaintBoundary?;
  if (boundary == null) return false;
  final image = await boundary.toImage(pixelRatio: 1080 / boundary.size.width);
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (card.currentContext == null) return false;
    return await const MethodChannel('hbg/letters').invokeMethod<bool>(
          share ? 'shareImage' : 'saveImage',
          bytes!.buffer.asUint8List(),
        ) ==
        true;
  } finally {
    image.dispose();
  }
}
