import 'package:material_ui/material_ui.dart';

import 'features/community/community_app.dart';
import 'state/app_settings.dart';
import 'state/community_store.dart';
import 'theme/app_theme.dart';

class SkillSproutApp extends StatefulWidget {
  const SkillSproutApp({super.key, this.store});
  final CommunityStore? store;
  @override
  State<SkillSproutApp> createState() => _SkillSproutAppState();
}

class _SkillSproutAppState extends State<SkillSproutApp>
    with WidgetsBindingObserver {
  late final _store = widget.store ?? CommunityStore();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    appSettings.addListener(_restyle);
    appSettings.load();
  }

  @override
  void dispose() {
    appSettings.removeListener(_restyle);
    WidgetsBinding.instance.removeObserver(this);
    if (widget.store == null) _store.dispose();
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (appSettings.theme == ThemeChoice.system) _restyle();
  }

  /// Colours are read from [AppColors] while building, so a palette change
  /// rebuilds every widget, including const ones, without losing any state
  /// (open pages, scroll positions, half-written posts).
  void _restyle() {
    if (!mounted) return;
    setState(() {});
    void mark(Element element) {
      element.markNeedsBuild();
      element.visitChildren(mark);
    }

    (context as Element).visitChildren(mark);
  }

  @override
  Widget build(BuildContext context) {
    final device = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final dark = appSettings.brightness(device) == Brightness.dark;
    return MaterialApp(
      title: 'Skill Sprout',
      debugShowCheckedModeBanner: false,
      // Built here so AppColors switches before any page builds.
      theme: AppTheme.build(dark ? AppPalette.night : AppPalette.daylight),
      themeAnimationDuration: Duration.zero,
      home: CommunityRoot(store: _store),
    );
  }
}
