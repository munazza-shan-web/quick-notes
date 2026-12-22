import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final folder = Platform.environment['QN_OUTPUT']!;
  final diagnostics = Directory('screenshots/diagnostics')
    ..createSync(recursive: true);
  await integrationDriver(
    responseDataCallback: null,
    onScreenshot:
        (String name, List<int> bytes, [Map<String, Object?>? args]) async {
          if (!RegExp(r'^[a-z0-9-]+$').hasMatch(name)) return false;
          final output = name.startsWith('failure-')
              ? File('${diagnostics.path}/$folder-$name.png')
              : File('screenshots/$folder/$name.png');
          await output.parent.create(recursive: true);
          await output.writeAsBytes(bytes, flush: true);
          print('Saved ${output.path} (${bytes.length} bytes)');
          return bytes.isNotEmpty;
        },
  );
}
