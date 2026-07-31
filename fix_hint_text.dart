import 'dart:io';

void main() {
  final files = [
    'lib/features/customers/presentation/screens/customer_list_screen.dart',
    'lib/features/pos/presentation/screens/pos_screen.dart',
    'lib/features/pos/presentation/screens/new_order_screen.dart',
    'lib/features/settings/presentation/screens/notification_settings_screen.dart',
  ];

  for (final path in files) {
    final file = File(path);
    if (!file.existsSync()) continue;
    
    String content = file.readAsStringSync();
    
    // Replace `hint:` with `hintText:` in these files.
    // They only use `InputDecoration` which requires `hintText:`.
    content = content.replaceAll(RegExp(r'\bhint:\s*'), 'hintText: ');
    
    file.writeAsStringSync(content);
    print('Fixed \$path');
  }
}
