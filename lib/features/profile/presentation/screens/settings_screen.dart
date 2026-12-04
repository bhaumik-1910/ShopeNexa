import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeModeStr = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeader('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _ThemeOptionCard(
                      label: 'System',
                      subtitle: 'Auto switch',
                      icon: Icons.brightness_auto_rounded,
                      isSelected: themeModeStr == 'system',
                      onTap: () => ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode('system'),
                    ),
                    const SizedBox(width: 10),
                    _ThemeOptionCard(
                      label: 'Light',
                      subtitle: 'Clean & bright',
                      icon: Icons.light_mode_rounded,
                      isSelected: themeModeStr == 'light',
                      onTap: () => ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode('light'),
                    ),
                    const SizedBox(width: 10),
                    _ThemeOptionCard(
                      label: 'Dark',
                      subtitle: 'OLED midnight',
                      icon: Icons.dark_mode_rounded,
                      isSelected: themeModeStr == 'dark',
                      onTap: () => ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode('dark'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 0, indent: 16, endIndent: 16),

          const _SectionHeader('Notifications'),
          _ToggleTile(
            icon: Icons.shopping_bag_outlined,
            title: 'Order Updates',
            subtitle: 'Get notified about order status',
            value: true,
            onChanged: (_) {},
          ),
          const Divider(height: 0, indent: 72),
          _ToggleTile(
            icon: Icons.local_offer_outlined,
            title: 'Offers & Promotions',
            subtitle: 'Deals, discounts and offers',
            value: true,
            onChanged: (_) {},
          ),

          const _SectionHeader('About'),
          const _InfoTile(
            icon: Icons.info_outline,
            title: 'App Version',
            value: '1.0.0',
          ),
          const Divider(height: 0, indent: 72),
          _InfoTile(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            value: '',
            onTap: () {},
          ),
          const Divider(height: 0, indent: 72),
          _InfoTile(
            icon: Icons.description_outlined,
            title: 'Terms of Service',
            value: '',
            onTap: () {},
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  final String label;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeOptionCard({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = isDark ? AppColors.primaryLight : AppColors.primary;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? primaryColor.withValues(alpha: isDark ? 0.2 : 0.08)
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? primaryColor
                  : theme.colorScheme.outline.withValues(alpha: 0.3),
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? primaryColor
                      : theme.colorScheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: isSelected
                      ? Colors.white
                      : (isDark ? AppColors.darkTextSecondary : AppColors.grey700),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? primaryColor : theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 10,
                  color: isSelected
                      ? primaryColor.withValues(alpha: 0.8)
                      : (isDark ? AppColors.darkTextMuted : AppColors.grey400),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w700,
          fontSize: 12,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _ToggleTile extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final Function(bool) onChanged;

  const _ToggleTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  State<_ToggleTile> createState() => _ToggleTileState();
}

class _ToggleTileState extends State<_ToggleTile> {
  late bool _value;

  @override
  void initState() {
    super.initState();
    _value = widget.value;
  }

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(widget.icon, color: AppColors.primary, size: 20),
      ),
      title: Text(widget.title),
      subtitle: Text(widget.subtitle,
          style: const TextStyle(color: AppColors.grey400, fontSize: 12)),
      value: _value,
      onChanged: (v) {
        setState(() => _value = v);
        widget.onChanged(v);
      },
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback? onTap;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
      title: Text(title),
      trailing: value.isNotEmpty
          ? Text(value, style: const TextStyle(color: AppColors.grey400))
          : const Icon(Icons.chevron_right, color: AppColors.grey300),
      onTap: onTap,
    );
  }
}
