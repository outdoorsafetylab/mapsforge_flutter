// Puts two PNGs side by side (left | right), optionally cropped: CROP=x,y,w,h. Not part of any PR.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final env = Platform.environment;
  testWidgets('compose', (tester) async {
    await tester.runAsync(() async {
      Future<ui.Image> load(String path) async {
        final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
        return (await codec.getNextFrame()).image;
      }

      final left = await load(env['LEFT']!), right = await load(env['RIGHT']!);
      final c = (env['CROP'] ?? '0,0,${left.width},${left.height}').split(',').map(double.parse).toList();
      final src = ui.Rect.fromLTWH(c[0], c[1], c[2], c[3]);
      const gap = 8.0;
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawRect(ui.Rect.fromLTWH(0, 0, c[2] * 2 + gap, c[3]), ui.Paint()..color = const ui.Color(0xFFFFFFFF));
      canvas.drawImageRect(left, src, ui.Rect.fromLTWH(0, 0, c[2], c[3]), ui.Paint());
      canvas.drawImageRect(right, src, ui.Rect.fromLTWH(c[2] + gap, 0, c[2], c[3]), ui.Paint());
      final out = await recorder.endRecording().toImage((c[2] * 2 + gap).round(), c[3].round());
      File(env['OUT']!).writeAsBytesSync((await out.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    });
  });
}
