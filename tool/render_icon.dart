// Run flutter test tool/render_icon.dart before dart run flutter_launcher_icons.
import 'dart:io';
import 'dart:ui';

import 'package:bmi_calculate/features/welcome/artwork.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Export launcher artwork', () async {
    for (final layer in ['app_icon', 'foreground', 'background']) {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder)..scale(10.24);
      if (layer != 'foreground') GaugeMark.drawBackground(canvas);
      if (layer != 'background') GaugeMark.drawDial(canvas);
      final picture = recorder.endRecording();
      final image = await picture.toImage(1024, 1024);
      final data = await image.toByteData(format: ImageByteFormat.png);
      await File('assets/icons/$layer.png')
          .writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
    }
  });
}
