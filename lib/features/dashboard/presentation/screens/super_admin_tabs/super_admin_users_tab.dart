import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../auth/domain/entities/user_entity.dart';
import '../../providers/platform_users_provider.dart';

/// Platform ke saare users — har business ke.
class SuperAdminUsersTab extends ConsumerStatefulWidget {
  const SuperAdminUsersTab({super.key});

  @override
  ConsumerState<SuperAdminUsersTab> createState() => _SuperAdminUsersTabState();
}

class _SuperAdminUsersTabState extends ConsumerState<SuperAdminUsersTab> {
  final _searchCtrl = TextEditingController();

  static final _dateFmt = DateFormat('d MMM yyyy');

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(platformUsersProvider);
    final users = state.filtered;

    return RefreshIndicator(
      onRefresh: () => ref.read(platformUsersProvider.notifier).fetch(),
      child: Column(
        children: [
          _header(state, isDark),
          Expanded(child: _body(state, users, isDark)),
        ],
      ),
    );
  }

  // ── Search + role filters ─────────────────────────────────────────────────
  Widget _header(PlatformUsersState state, bool isDark) {
    final counts = state.countsByRole;
    // Sirf wo roles dikhayein jin ke users waqai mojood hain.
    final roles = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (q) =>
                      ref.read(platformUsersProvider.notifier).setSearch(q),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Naam, email, phone, ya business...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                    filled: true,
                    fillColor:
                        isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${state.users.length}',
                      style: AppTextStyles.titleSmall.copyWith(
                        color: AppColors.primary,
                        fontFeatures: const [],
                      )),
                  Text('users',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      )),
                ],
              ),
            ],
          ),
        ),
        if (roles.isNotEmpty)
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    selected: state.roleFilter == null,
                    label: Text('All  ${state.users.length}'),
                    onSelected: (_) => ref
                        .read(platformUsersProvider.notifier)
                        .setRoleFilter(null),
                  ),
                ),
                ...roles.map((role) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: state.roleFilter == role,
                        label: Text('${role.displayName}  ${counts[role]}'),
                        onSelected: (sel) => ref
                            .read(platformUsersProvider.notifier)
                            .setRoleFilter(sel ? role : null),
                      ),
                    )),
              ],
            ),
          ),
      ],
    );
  }

  // ── List ──────────────────────────────────────────────────────────────────
  Widget _body(
      PlatformUsersState state, List<PlatformUser> users, bool isDark) {
    if (state.isLoading && state.users.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null && state.users.isEmpty) {
      return _message(
        isDark: isDark,
        icon: Icons.cloud_off_rounded,
        title: 'Users load nahi huye',
        subtitle: state.error!,
      );
    }

    if (users.isEmpty) {
      return _message(
        isDark: isDark,
        icon: Icons.people_outline_rounded,
        title: state.users.isEmpty ? 'Koi user nahi' : 'Koi user nahi mila',
        subtitle: state.users.isEmpty
            ? 'Business banane pe uska owner yahan nazar aayega.'
            : 'Search ya filter badal kar dekhein.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      itemCount: users.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) => _userCard(users[i], isDark),
    );
  }

  Widget _userCard(PlatformUser entry, bool isDark) {
    final user = entry.user;
    final active = user.isActive;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active
              ? (isDark ? AppColors.borderDark : AppColors.borderLight)
              : AppColors.error.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 21,
            backgroundColor: _roleColor(user.role).withValues(alpha: 0.14),
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
              style: AppTextStyles.labelMedium
                  .copyWith(color: _roleColor(user.role)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        user.name.isEmpty ? user.email : user.name,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: _roleColor(user.role).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(user.role.displayName,
                          style: AppTextStyles.labelSmall
                              .copyWith(color: _roleColor(user.role))),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    entry.businessName ?? 'No business',
                    user.email,
                    'Joined ${_dateFmt.format(user.createdAt)}',
                  ].join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: active,
            onChanged: (v) async {
              final error = await ref
                  .read(platformUsersProvider.notifier)
                  .setActive(user.id, v);

              if (!context.mounted || error == null) return;

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(error),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Color _roleColor(UserRole role) {
    switch (role) {
      case UserRole.superAdmin:
        return AppColors.memberPlatinum;
      case UserRole.businessOwner:
        return AppColors.memberGold;
      case UserRole.branchManager:
        return AppColors.primary;
      case UserRole.customer:
        return AppColors.success;
      default:
        return AppColors.accent;
    }
  }

  Widget _message({
    required bool isDark,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 70),
      children: [
        Icon(icon, size: 56, color: AppColors.primary.withValues(alpha: 0.4)),
        const SizedBox(height: 16),
        Text(title,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleMedium.copyWith(
              color: isDark
                  ? AppColors.textPrimaryDark
                  : AppColors.textPrimaryLight,
            )),
        const SizedBox(height: 8),
        Text(subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            )),
      ],
    );
  }
}
