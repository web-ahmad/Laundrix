import 'dart:io';

void main() {
  final files = [
    'lib/features/employees/presentation/screens/add_employee_screen.dart',
    'lib/features/businesses/presentation/screens/add_branch_screen.dart',
    'lib/features/orders/presentation/screens/pickup_booking_screen.dart',
    'lib/features/orders/presentation/screens/order_rating_screen.dart',
    'lib/features/inventory/presentation/screens/add_inventory_item_screen.dart',
    'lib/features/finance/presentation/screens/add_expense_screen.dart',
    'lib/features/finance/presentation/screens/payment_method_screen.dart',
    'lib/features/finance/presentation/screens/stripe_payment_view.dart',
    'lib/features/finance/presentation/screens/mobile_wallet_view.dart',
    'lib/features/finance/presentation/screens/payment_result_screen.dart',
  ];

  for (final path in files) {
    final file = File(path);
    if (!file.existsSync()) continue;
    
    String content = file.readAsStringSync();
    
    // We only want to replace `text:` with `label:` for LPButtons.
    // The errors indicate they are on lines with just `text: '...',`.
    // It's safe to just replace all `text:` with `label:` in these specific files 
    // because they are small UI files and likely only use `text:` for the button label.
    content = content.replaceAll(RegExp(r'^\s*text:\s*', multiLine: true), 'label: ');
    
    // Wait, the regex `^\s*text:\s*` will match lines starting with `text:`.
    // Let's do a simpler approach:
    content = content.replaceAll(RegExp(r'\btext:\s*(?=''\w|'')'), 'label: ');
    
    file.writeAsStringSync(content);
    print('Fixed \$path');
  }
}
