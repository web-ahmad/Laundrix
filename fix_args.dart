import 'dart:io';

void main() {
  final dir = Directory('lib');
  final files = dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));

  for (final file in files) {
    String content = file.readAsStringSync();
    bool modified = false;

    if (content.contains('hintText:')) {
      content = content.replaceAll('hintText:', 'hint:');
      modified = true;
    }

    if (modified) {
      file.writeAsStringSync(content);
      print('Fixed \${file.path}');
    }
  }
}
