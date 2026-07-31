// lib/features/splash/presentation/screens/splash_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _navigate();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _navigate() async {
    // Splash animation aur session restore dono saath chalte hain — jo lamba
    // ho us ka intezar. Pehle sirf 2.8s ruk kar currentUserProvider parh liya
    // jata tha, jo us waqt tak bharta hi nahi tha (har baar login screen).
    await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 2800)),
      ref.read(appStartupProvider.future).catchError((_) {}),
    ]);
    if (!mounted) return;

    final prefs = await SharedPreferences.getInstance();
    final onboardingDone = prefs.getBool(AppConstants.kOnboardingDone) ?? false;
    final user = ref.read(currentUserProvider);

    if (!mounted) return;

    if (!onboardingDone) {
      context.go('/onboarding');
    } else if (user != null) {
      context.go(user.role.dashboardRoute);
    } else {
      context.go('/role-selection');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    const Color(0xFF0A0F1E),
                    const Color(0xFF0D1B3E),
                    const Color(0xFF1A0A2E),
                  ]
                : [
                    const Color(0xFF1D4ED8),
                    const Color(0xFF2563EB),
                    const Color(0xFF7C3AED),
                  ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Background circles
              Positioned(
                top: -80,
                right: -80,
                child: _buildGlassCircle(200, isDark),
              ),
              Positioned(
                bottom: -60,
                left: -60,
                child: _buildGlassCircle(160, isDark),
              ),
              Positioned(
                top: MediaQuery.of(context).size.height * 0.35,
                right: -40,
                child: _buildGlassCircle(100, isDark),
              ),

              // Main content
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo container
                    _buildLogoCard(isDark),

                    const SizedBox(height: 32),

                    // App name
                    Text(
                      AppConstants.appName,
                      style: AppTextStyles.displaySmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    )
                        .animate()
                        .fadeIn(delay: 600.ms, duration: 600.ms)
                        .slideY(begin: 0.3, end: 0),

                    const SizedBox(height: 8),

                    Text(
                      AppConstants.appTagline,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Colors.white.withValues(alpha: 0.7),
                        letterSpacing: 1.5,
                      ),
                    )
                        .animate()
                        .fadeIn(delay: 800.ms, duration: 600.ms),

                    const SizedBox(height: 80),

                    // Loading indicator
                    _buildLoadingIndicator()
                        .animate()
                        .fadeIn(delay: 1200.ms, duration: 400.ms),
                  ],
                ),
              ),

              // Version tag
              Positioned(
                bottom: 32,
                left: 0,
                right: 0,
                child: Text(
                  'v${AppConstants.appVersion}',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.4),
                  ),
                ).animate().fadeIn(delay: 1400.ms),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoCard(bool isDark) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2 + _pulseController.value * 0.1),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.08 + _pulseController.value * 0.05),
                blurRadius: 20 + _pulseController.value * 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: child,
        );
      },
      child: Center(
        child: const Text(
          '🧺',
          style: TextStyle(fontSize: 52),
        ),
      )
          .animate()
          .scale(
            delay: 200.ms,
            duration: 600.ms,
            curve: Curves.elasticOut,
          )
          .fadeIn(delay: 200.ms),
    );
  }

  Widget _buildGlassCircle(double size, bool isDark) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.04),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return SizedBox(
      width: 120,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 3,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Loading...',
            style: AppTextStyles.labelSmall.copyWith(
              color: Colors.white.withValues(alpha: 0.5),
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}
