import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/localization/app_localization.dart';
import '../bloc/app_settings_bloc.dart';
import '../widgets/glass_panel.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppSettingsBloc, AppSettingsState>(
      builder: (context, settings) {
        final isDark = settings.isDarkMode;
        final colors = Theme.of(context).colorScheme;

        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomRight,
                end: Alignment.topLeft,
                colors: isDark
                    ? const [Color(0xFF000000), Color(0xFF001220)]
                    : const [Color(0xFFF4FAFF), Color(0xFFDFF6FF)],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Text(
                      context.tr('settings').toUpperCase(),
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontSize: 32,
                        letterSpacing: 2,
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 40),
                    _buildGlassSetting(
                      title: context.tr('ai_sensitivity'),
                      child: Slider(
                        value: settings.sensitivity,
                        activeColor: colors.primary,
                        inactiveColor: colors.onSurface.withValues(alpha: 0.14),
                        onChanged: (value) => context
                            .read<AppSettingsBloc>()
                            .add(SensitivityChanged(value)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildGlassSetting(
                      title: context.tr('language'),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _langChip(context, 'uzbek', const Locale('uz', 'UZ')),
                          _langChip(
                            context,
                            'english',
                            const Locale('en', 'US'),
                          ),
                          _langChip(
                            context,
                            'russian',
                            const Locale('ru', 'RU'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildGlassSetting(
                      title: context.tr('theme'),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isDark
                                ? context.tr('dark_mode')
                                : context.tr('light_mode'),
                            style: TextStyle(
                              color: colors.onSurface.withValues(alpha: 0.78),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Switch(
                            value: isDark,
                            activeThumbColor: colors.primary,
                            onChanged: (value) {
                              context.read<AppSettingsBloc>().add(
                                ThemeModeChanged(
                                  value ? ThemeMode.dark : ThemeMode.light,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _langChip(BuildContext context, String key, Locale locale) {
    final settings = context.watch<AppSettingsBloc>().state;
    final isSelected = settings.locale.languageCode == locale.languageCode;
    final colors = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: () => context.read<AppSettingsBloc>().add(LocaleChanged(locale)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.primary.withValues(alpha: 0.16)
              : Colors.transparent,
          border: Border.all(
            color: colors.primary.withValues(alpha: isSelected ? 0.9 : 0.45),
            width: 0.5,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          context.tr(key),
          style: TextStyle(
            color: isSelected ? colors.primary : colors.onSurface,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildGlassSetting({required String title, required Widget child}) {
    return GlassPanel(
      glow: true,
      child: Builder(
        builder: (context) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.68),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              child,
            ],
          );
        },
      ),
    );
  }
}
