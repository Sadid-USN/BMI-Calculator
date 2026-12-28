// flutter test tool/render_ios_launch.dart
import 'dart:io';
import 'dart:ui';

import 'package:bmi_calculate/features/welcome/artwork.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Render the iOS launch mark at all three scales', () async {
    const directory = 'ios/Runner/Assets.xcassets/LaunchImage.imageset';
    for (final scale in [1, 2, 3]) {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder)..scale(1.2 * scale);
      GaugeMark.drawDial(canvas);
      final picture = recorder.endRecording();
      final image = await picture.toImage(120 * scale, 120 * scale);
      final data = await image.toByteData(format: ImageByteFormat.png);
      final suffix = scale == 1 ? '' : '@${scale}x';
      await File('$directory/LaunchImage$suffix.png')
          .writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
    }
  });
}
