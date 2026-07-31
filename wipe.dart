import 'package:supabase/supabase.dart';

void main() async {
  final supabaseUrl = 'https://yxfvpkgtzkyudehidhow.supabase.co';
  final supabaseKey = 'sb_publishable_lvk6WJeVZoGoMYj3m0sjOQ_uKz9UR2g';

  final client = SupabaseClient(supabaseUrl, supabaseKey);

  final tables = [
    'expenses',
    'inventory',
    'order_garments',
    'order_items',
    'orders',
    'employees',
    'customers',
    'services',
    'branches'
  ];

  print('Starting to wipe database...');

  for (final table in tables) {
    try {
      await client.from(table).delete().neq('id', '00000000-0000-0000-0000-000000000000');
      print('Wiped table: $table');
    } catch (e) {
      print('Failed to wipe $table: $e');
    }
  }

  print('Database wipe complete!');
}
