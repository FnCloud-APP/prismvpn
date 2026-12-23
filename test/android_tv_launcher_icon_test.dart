import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

String _androidAttribute(String source, String element, String attribute) {
  final elementTag = RegExp('<$element\\b[^>]*>').firstMatch(source)!.group(0)!;
  return RegExp(
    'android:$attribute="([^"]+)"',
  ).firstMatch(elementTag)!.group(1)!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('TV launcher icons meet density-specific minimum sizes', () async {
    const expectedSizes = {
      'mdpi': 80,
      'hdpi': 120,
      'xhdpi': 160,
      'xxhdpi': 240,
      'xxxhdpi': 320,
    };

    for (final MapEntry(key: density, value: size) in expectedSizes.entries) {
      final file = File(
        'android/app/src/main/res/'
        'mipmap-television-$density/ic_launcher.webp',
      );
      expect(file.existsSync(), isTrue, reason: 'missing ${file.path}');

      final codec = await ui.instantiateImageCodec(await file.readAsBytes());
      final frame = await codec.getNextFrame();
      expect(
        (frame.image.width, frame.image.height),
        (size, size),
        reason: file.path,
      );
      frame.image.dispose();
      codec.dispose();
    }
  });

  test('phone and TV share a centered, unclipped adaptive icon', () async {
    const res = 'android/app/src/main/res';
    for (final name in [
      'anydpi-v26/ic_launcher',
      'anydpi-v26/ic_launcher_round',
      'television-anydpi-v26/ic_launcher',
    ]) {
      final xml = File('$res/mipmap-$name.xml').readAsStringSync();
      expect(
        _androidAttribute(xml, 'foreground', 'drawable'),
        '@drawable/ic_launcher_foreground',
      );
      expect(
        _androidAttribute(xml, 'background', 'drawable'),
        '@color/ic_launcher_background',
      );
    }

    final file = File('$res/drawable-xxxhdpi/ic_launcher_foreground.png');
    final codec = await ui.instantiateImageCodec(await file.readAsBytes());
    addTearDown(codec.dispose);
    final image = (await codec.getNextFrame()).image;
    addTearDown(image.dispose);
    const scale = 4;
    const side = 108 * scale;
    expect((image.width, image.height), (side, side));
    final pixels = (await image.toByteData())!;
    var left = side, top = side, right = 0, bottom = 0;
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        if (pixels.getUint8((y * side + x) * 4 + 3) == 0) continue;
        if (x < left) left = x;
        if (y < top) top = y;
        if (x >= right) right = x + 1;
        if (y >= bottom) bottom = y + 1;
      }
    }
    final bounds = ui.Rect.fromLTRB(
      left / scale,
      top / scale,
      right / scale,
      bottom / scale,
    );
    expect(bounds.width, greaterThan(48));
    expect(bounds.width, equals(bounds.height));
    expect(bounds.width, lessThanOrEqualTo(72));
    expect(bounds.center, const ui.Offset(54, 54));
  });
}
