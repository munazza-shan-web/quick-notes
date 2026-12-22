import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import '../tool/screenshots.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final scene in scenes) {
    testWidgets('QuickNotes $scene', (tester) async {
      try {
        await openScene(tester, scene);
        await tester.pumpAndSettle();
        verifyScene(tester, scene);
        print('Verified $scene at ${tester.view.physicalSize}');
        final bytes = await binding.takeScreenshot(filename(scene));
        expect(bytes, isNotEmpty);
      } catch (error, stack) {
        print('Failed $scene: $error\n$stack');
        try {
          await binding.takeScreenshot('failure-$scene');
        } catch (captureError) {
          print('Native diagnostic capture failed: $captureError');
        }
        rethrow;
      }
    });
  }
}
