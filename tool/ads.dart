import 'dart:io';

void main(List<String> args) {
  if (args.length != 1 || !['on', 'off'].contains(args.first))
    throw ArgumentError('Use on or off');
  final enabled = args.first == 'on';
  final manifest = File('android/app/src/main/AndroidManifest.xml');
  final pub = File('pubspec.yaml');
  const dep = '  google_mobile_ads: ^7.0.0\n';
  const meta =
      '  <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="ca-app-pub-3940256099942544~3347511713"/>\n';
  final m = manifest.readAsStringSync().replaceAll(meta, '');
  final p = pub.readAsStringSync().replaceAll(dep, '');
  manifest.writeAsStringSync(
    enabled ? m.replaceFirst('  <activity', meta + '  <activity') : m,
  );
  pub.writeAsStringSync(
    enabled ? p.replaceFirst('\ndependencies:\n', '\ndependencies:\n$dep') : p,
  );
  File('monetization/${args.first}.template').copySync('lib/ads.dart');
  print('Ads ${args.first}. Run flutter pub get and rebuild.');
}
