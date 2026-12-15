import 'dart:io';
import 'dart:convert';

void main() {
  for (final id in ['privacy', 'terms']) {
    final title = id == 'privacy' ? 'Privacy Policy' : 'Terms and Conditions';
    final body = const HtmlEscape()
        .convert(File('assets/$id.txt').readAsStringSync())
        .split('\n\n')
        .map((p) => p.length < 50 ? '<h2>$p</h2>' : '<p>$p</p>')
        .join('\n');
    File('docs/$id.html').writeAsStringSync(
      '''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>$title | Quick Notes &amp; Checklist</title><style>body{max-width:42rem;margin:3rem auto;padding:0 1rem;font:17px/1.65 system-ui;color:#23243a;overflow-wrap:anywhere}h1,h2{color:#4938a4}h2{font-size:1.2rem}p{white-space:pre-line}</style><main>Quick Notes &amp; Checklist<h1>$title</h1>$body</main></html>''',
    );
  }
}
