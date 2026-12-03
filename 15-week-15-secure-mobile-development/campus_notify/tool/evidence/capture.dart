import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:flutter_test/flutter_test.dart';

Future<void> loadEvidenceFonts() async {
  final candidates = [
    'C:/Windows/Fonts/segoeui.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  ];
  final path = candidates.firstWhere((path) => File(path).existsSync());
  final bytes = File(path).readAsBytesSync();
  for (final family in ['Roboto', 'Ahem']) {
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

Future<void> captureWidget(
  WidgetTester tester,
  GlobalKey key,
  String name,
) async {
  await tester.pumpAndSettle();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final rendered = await boundary.toImage(pixelRatio: 1);
    final data = await rendered.toByteData(format: ui.ImageByteFormat.png);
    final file = File('../screenshots/$name');
    file.parent.createSync(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
    rendered.dispose();
  });
}
