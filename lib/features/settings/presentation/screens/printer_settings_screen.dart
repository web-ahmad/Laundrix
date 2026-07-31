import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class PrinterSettingsScreen extends StatefulWidget {
  const PrinterSettingsScreen({super.key});

  @override
  State<PrinterSettingsScreen> createState() => _PrinterSettingsScreenState();
}

class _PrinterSettingsScreenState extends State<PrinterSettingsScreen> {
  bool _isScanning = false;
  String? _connectedDevice;

  void _scanForPrinters() async {
    setState(() => _isScanning = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _isScanning = false);
  }

  void _connectToPrinter(String name) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      Navigator.pop(context);
      setState(() => _connectedDevice = name);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connected to $name successfully!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final mockDevices = [
      {'name': 'EPSON TM-T88VI', 'mac': '00:11:22:33:44:55'},
      {'name': 'Zebra ZQ320', 'mac': 'AA:BB:CC:DD:EE:FF'},
      {'name': 'Star TSP100III', 'mac': '11:22:33:44:55:66'},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hardware & Printers'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Current Status
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _connectedDevice != null
                    ? AppColors.success.withValues(alpha: 0.5)
                    : (isDark ? AppColors.borderDark : AppColors.borderLight),
                width: _connectedDevice != null ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (_connectedDevice != null ? AppColors.success : AppColors.error).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.print_rounded,
                    color: _connectedDevice != null ? AppColors.success : AppColors.error,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Thermal Printer',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _connectedDevice != null ? 'Connected: $_connectedDevice' : 'No printer connected',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: _connectedDevice != null 
                              ? AppColors.success 
                              : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                          fontWeight: _connectedDevice != null ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_connectedDevice != null)
                  TextButton(
                    onPressed: () => setState(() => _connectedDevice = null),
                    style: TextButton.styleFrom(foregroundColor: AppColors.error),
                    child: const Text('Disconnect'),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Available Devices
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Available Devices',
                style: AppTextStyles.titleMedium.copyWith(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
              if (_isScanning)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                TextButton.icon(
                  onPressed: _scanForPrinters,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Scan'),
                ),
            ],
          ),
          const SizedBox(height: 12),

          if (!_isScanning)
            ...mockDevices.map((d) {
              final isConnected = _connectedDevice == d['name'];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
                child: ListTile(
                  leading: const Icon(Icons.bluetooth_rounded, color: AppColors.primary),
                  title: Text(
                    d['name']!,
                    style: AppTextStyles.titleSmall.copyWith(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                  ),
                  subtitle: Text(d['mac']!),
                  trailing: isConnected
                      ? const Icon(Icons.check_circle_rounded, color: AppColors.success)
                      : TextButton(
                          onPressed: () => _connectToPrinter(d['name']!),
                          child: const Text('Pair'),
                        ),
                ),
              ).animate().fadeIn();
            })
          else
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Scanning for Bluetooth devices...',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
