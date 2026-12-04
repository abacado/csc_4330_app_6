import 'package:material_ui/material_ui.dart';

import '../../state/app_settings.dart';
import '../../state/community_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/soft.dart';
import 'community_app.dart';

void openSettings(BuildContext context, CommunityStore store) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SettingsPage(store: store)),
    );

/// Appearance and account settings.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.store});
  final CommunityStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, appSettings]),
    builder: (context, _) {
      final text = Theme.of(context).textTheme;
      final wide = isWide(context);
      final choices = [
        for (final choice in ThemeChoice.values)
          _ThemeOption(
            choice: choice,
            selected: appSettings.theme == choice,
            onTap: () => appSettings.setTheme(choice),
          ),
      ];
      return AppFrame(
        store: store,
        showNav: false,
        showHeader: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: pagePadding(context),
              children: [
                Row(
                  children: [
                    SoftIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Settings', style: packetType(wide ? 64 : 48)),
                const SizedBox(height: 28),
                Text('Appearance', style: text.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Saved on this device.',
                  style: text.bodySmall,
                ),
                const SizedBox(height: 14),
                Semantics(
                  label: 'Theme',
                  container: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (i, option) in choices.indexed) ...[
                        if (i > 0) const SizedBox(width: 10),
                        Expanded(child: option),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  appSettings.theme.description,
                  style: text.bodyMedium?.copyWith(color: AppColors.inkMuted),
                ),
                const SizedBox(height: 32),
                Text('Account', style: text.titleLarge),
                const SizedBox(height: 14),
                _AccountCard(store: store),
                const SizedBox(height: 32),
                Text('About', style: text.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'Skill Sprout 1.0.0. A community app for people who share '
                  'hobbies, built for CSC 4330.',
                  style: text.bodyMedium?.copyWith(color: AppColors.inkMuted),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.choice,
    required this.selected,
    required this.onTap,
  });
  final ThemeChoice choice;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    inMutuallyExclusiveGroup: true,
    label: choice.label,
    excludeSemantics: true,
    child: Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(
          color: selected ? AppColors.moss : AppColors.line,
          width: selected ? 2.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: SizedBox(
                  height: 84,
                  child: switch (choice) {
                    ThemeChoice.light => const _Swatch(AppPalette.daylight),
                    ThemeChoice.dark => const _Swatch(AppPalette.night),
                    ThemeChoice.system => const Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _Swatch(AppPalette.daylight)),
                        Expanded(child: _Swatch(AppPalette.night)),
                      ],
                    ),
                  },
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      choice.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        fontVariations: fontAxes(weight: 700, width: 85),
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  AnimatedOpacity(
                    opacity: selected ? 1 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.moss,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A tiny picture of the app in [palette]: the bench, a packet and two
/// lines of text.
class _Swatch extends StatelessWidget {
  const _Swatch(this.palette);
  final AppPalette palette;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: palette.paper,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            height: 30,
            child: ClipPath(
              clipper: const CrimpClipper(tooth: 6, depth: 4, radius: 3),
              child: ColoredBox(color: palette.moss),
            ),
          ),
          const Spacer(),
          FractionallySizedBox(
            widthFactor: 0.8,
            child: Container(height: 6, color: palette.ink),
          ),
          const SizedBox(height: 5),
          FractionallySizedBox(
            widthFactor: 0.55,
            child: Container(height: 6, color: palette.inkMuted),
          ),
        ],
      ),
    ),
  );
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.store});
  final CommunityStore store;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SoftCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialAvatar(store.name, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(store.name, style: text.titleMedium),
                    Text(
                      store.isCloud
                          ? 'Signed in. Your posts and messages sync across devices.'
                          : 'Local demo. Everything is saved in this browser only.',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton(
                onPressed: () => selectTab(context, 4),
                child: const Text('Edit profile'),
              ),
              OutlinedButton(
                onPressed: () async {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                  await store.signOut();
                },
                child: Text(store.isCloud ? 'Sign out' : 'Switch demo member'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
