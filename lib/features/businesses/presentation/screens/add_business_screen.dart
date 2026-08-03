import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_text_field.dart';

enum LoginFlow { magicLink, defaultPassword }

class AddBusinessScreen extends ConsumerStatefulWidget {
  const AddBusinessScreen({super.key});

  @override
  ConsumerState<AddBusinessScreen> createState() => _AddBusinessScreenState();
}

class _AddBusinessScreenState extends ConsumerState<AddBusinessScreen> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _ownerEmailController = TextEditingController();
  final _ownerPasswordController = TextEditingController();
  final _ownerPhoneController = TextEditingController();
  
  bool _isLoading = false;
  String? _selectedPlanId = '1';
  LoginFlow _loginFlow = LoginFlow.magicLink;

  // Mocked Plans for the dropdown
  final List<Map<String, String>> _plans = [
    {'id': '1', 'name': 'Basic Plan - Rs. 3000/month'},
    {'id': '2', 'name': 'Pro Plan - Rs. 7000/month'},
  ];

  @override
  void dispose() {
    _businessNameController.dispose();
    _ownerNameController.dispose();
    _ownerEmailController.dispose();
    _ownerPasswordController.dispose();
    _ownerPhoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    try {
      final supabase = ref.read(supabaseClientProvider);
      
      // Default password handling
      final passwordToUse = _loginFlow == LoginFlow.defaultPassword 
          ? _ownerPasswordController.text.trim()
          : 'Temp@1234'; // In a real scenario, this would be auto-generated and sent via magic link

      await supabase.rpc('create_business_and_owner', params: {
        'p_business_name': _businessNameController.text.trim(),
        'p_owner_name': _ownerNameController.text.trim(),
        'p_owner_email': _ownerEmailController.text.trim(),
        'p_owner_phone': _ownerPhoneController.text.trim(),
        'p_owner_password': passwordToUse,
        // In real backend: 'p_plan_id': _selectedPlanId
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Business Created Successfully!')),
      );
      context.pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Business'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Business Details',
                style: AppTextStyles.titleMedium.copyWith(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 16),
              LPTextField(
                controller: _businessNameController,
                label: 'Business Name',
                prefixIcon: Icons.business_rounded,
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              
              // Subscription Plan Dropdown
              DropdownButtonFormField<String>(
                value: _selectedPlanId,
                decoration: InputDecoration(
                  labelText: 'Select Plan',
                  prefixIcon: const Icon(Icons.card_membership_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: _plans.map((plan) {
                  return DropdownMenuItem<String>(
                    value: plan['id'],
                    child: Text(plan['name']!),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedPlanId = value;
                  });
                },
                validator: (v) => v == null ? 'Please select a plan' : null,
              ),

              const SizedBox(height: 32),
              Text(
                'Owner Details',
                style: AppTextStyles.titleMedium.copyWith(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 16),
              LPTextField(
                controller: _ownerNameController,
                label: 'Owner Full Name',
                prefixIcon: Icons.person_rounded,
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              LPTextField(
                controller: _ownerEmailController,
                label: 'Owner Email',
                prefixIcon: Icons.email_rounded,
                keyboardType: TextInputType.emailAddress,
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              LPTextField(
                controller: _ownerPhoneController,
                label: 'Owner Phone (WhatsApp)',
                prefixIcon: Icons.phone_rounded,
                keyboardType: TextInputType.phone,
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 32),
              
              Text(
                'Owner Login Access',
                style: AppTextStyles.titleMedium.copyWith(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 8),
              
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                ),
                child: Column(
                  children: [
                    RadioListTile<LoginFlow>(
                      title: const Text('Flow A: Send Welcome Email (Magic Link)'),
                      subtitle: const Text('Auto-generates password & sends setup email'),
                      value: LoginFlow.magicLink,
                      groupValue: _loginFlow,
                      onChanged: (LoginFlow? value) {
                        setState(() {
                          _loginFlow = value!;
                        });
                      },
                    ),
                    const Divider(height: 1),
                    RadioListTile<LoginFlow>(
                      title: const Text('Flow B: Set Default Password'),
                      subtitle: const Text('Manually share credentials with owner'),
                      value: LoginFlow.defaultPassword,
                      groupValue: _loginFlow,
                      onChanged: (LoginFlow? value) {
                        setState(() {
                          _loginFlow = value!;
                        });
                      },
                    ),
                  ],
                ),
              ),

              if (_loginFlow == LoginFlow.defaultPassword) ...[
                const SizedBox(height: 16),
                LPTextField(
                  controller: _ownerPasswordController,
                  label: 'Default Password',
                  prefixIcon: Icons.lock_rounded,
                  obscureText: true,
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
              ],
              
              const SizedBox(height: 32),
              LPButton(
                label: 'Create Business',
                onPressed: _submit,
                isLoading: _isLoading,
                fullWidth: true,
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
