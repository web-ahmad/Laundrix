import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_text_field.dart';
import '../../domain/entities/branch_entity.dart';
import '../providers/branch_provider.dart';

class AddBranchScreen extends ConsumerStatefulWidget {
  const AddBranchScreen({super.key});

  @override
  ConsumerState<AddBranchScreen> createState() => _AddBranchScreenState();
}

class _AddBranchScreenState extends ConsumerState<AddBranchScreen> {
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isFranchise = false;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _saveBranch() {
    if (_nameController.text.isEmpty || _addressController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    final newBranch = BranchEntity(
      id: 'br_${DateTime.now().millisecondsSinceEpoch}',
      businessId: 'biz_1',
      name: _nameController.text,
      address: _addressController.text,
      phone: _phoneController.text,
      isFranchise: _isFranchise,
      createdAt: DateTime.now(),
    );

    ref.read(branchListProvider.notifier).addBranch(newBranch);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Branch / Franchise')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LPTextField(
              controller: _nameController,
              label: 'Branch Name *',
              hint: 'e.g., Downtown Laundry',
            ),
            const SizedBox(height: 16),
            LPTextField(
              controller: _addressController,
              label: 'Address *',
              hint: 'Full physical address',
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            LPTextField(
              controller: _phoneController,
              label: 'Phone Number',
              hint: 'e.g., +1 234 567 8900',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 24),
            SwitchListTile(
              title: const Text('Is this a Franchise?'),
              subtitle: const Text('Check if this branch is owned by a franchisee.'),
              value: _isFranchise,
              onChanged: (val) {
                setState(() {
                  _isFranchise = val;
                });
              },
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 40),
            LPButton(
label: 'Save Branch',
              onPressed: _saveBranch,
            ),
          ],
        ),
      ),
    );
  }
}
