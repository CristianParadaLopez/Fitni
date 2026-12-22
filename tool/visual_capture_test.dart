// Capturas de los widgets reales con datos de ejemplo, sin navegador ni Firebase.
import 'dart:io';

import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'visual_preview.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final root =
        Platform.environment['LOOKSMUSCLE_FLUTTER_ROOT'] ??
        Platform.environment['FLUTTER_ROOT'];
    if (root == null) throw StateError('Configura LOOKSMUSCLE_FLUTTER_ROOT.');
    final font = FontLoader('Roboto');
    for (final name in [
      'roboto-regular.ttf',
      'roboto-medium.ttf',
      'roboto-bold.ttf',
    ]) {
      font.addFont(
        Future.value(
          ByteData.sublistView(
            File(
              '$root/bin/cache/artifacts/material_fonts/$name',
            ).readAsBytesSync(),
          ),
        ),
      );
    }
    await font.load();
    await (FontLoader('packages/lucide_icons_flutter/Lucide')..addFont(
          rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final shot in [
    ('rutinas_movil', null, const Size(390, 1000)),
    ('sesion_movil', 'session', const Size(390, 1100)),
    ('biblioteca_escritorio', 'library', const Size(1200, 1000)),
  ]) {
    testWidgets('captura ${shot.$1}', (tester) async {
      tester.view.physicalSize = shot.$3;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = await tester.runAsync(
        () => buildVisualPreview(screen: shot.$2),
      );
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: app!));
      await tester.pump(const Duration(milliseconds: 400));
      for (var frame = 0; frame < 8; frame++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('build/visual_review').createSync(recursive: true);
        File(
          'build/visual_review/${shot.$1}.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await tester.pumpWidget(const SizedBox());
    });
  }
}
