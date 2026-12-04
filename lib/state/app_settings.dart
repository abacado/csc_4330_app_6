import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which palette the app uses.
enum ThemeChoice {
  light('Daylight', 'Light surfaces, dark text'),
  dark('Night', 'Dark surfaces, easier on the eyes at night'),
  system('Match device', 'Follows your phone or computer setting');

  const ThemeChoice(this.label, this.description);
  final String label;
  final String description;
}

/// Device-level preferences. Saved on this device only, never uploaded.
class AppSettings extends ChangeNotifier {
  static const _themeKey = 'skill_sprout_theme';

  ThemeChoice theme = ThemeChoice.system;

  Future<void> load() async {
    try {
      final saved = await SharedPreferencesAsync().getString(_themeKey);
      final choice = ThemeChoice.values.where((c) => c.name == saved);
      if (choice.isNotEmpty && choice.first != theme) {
        theme = choice.first;
        notifyListeners();
      }
    } catch (_) {
      // Storage is unavailable (tests, private browsing): keep the default.
    }
  }

  Future<void> setTheme(ThemeChoice choice) async {
    if (choice == theme) return;
    theme = choice;
    notifyListeners();
    try {
      await SharedPreferencesAsync().setString(_themeKey, choice.name);
    } catch (_) {
      // Not saved; the choice still applies until the app closes.
    }
  }

  Brightness brightness(Brightness device) => switch (theme) {
    ThemeChoice.light => Brightness.light,
    ThemeChoice.dark => Brightness.dark,
    ThemeChoice.system => device,
  };
}

/// One settings object for the whole app.
final appSettings = AppSettings();
