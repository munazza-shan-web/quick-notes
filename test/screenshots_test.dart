import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../tool/screenshots.dart' as shots;

void main() {
  for (final (name, size, scale) in [
    ('phone', const Size(1320, 2868), 3.0),
    ('tablet', const Size(2064, 2752), 2.0),
  ]) {
    for (final scene in shots.scenes) {
      testWidgets('$name $scene', (t) async {
        t.view.padding = FakeViewPadding(
          top: name == 'phone' ? 186 : 48,
          bottom: name == 'phone' ? 102 : 40,
        );
        addTearDown(t.view.resetPadding);
        t.view.physicalSize = size;
        t.view.devicePixelRatio = scale;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await shots.openScene(t, scene);
        expect(t.takeException(), isNull);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
    }
  }
}
