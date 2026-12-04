import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skill_sprout/app.dart';
import 'package:skill_sprout/state/app_settings.dart';
import 'package:skill_sprout/state/community_store.dart';
import 'package:skill_sprout/theme/app_theme.dart';

const _key = ValueKey('appearance-boundary');
const _capture = bool.fromEnvironment('CAPTURE_PREVIEWS');

Future<void> _shot(WidgetTester tester, String name) async {
  if (!_capture) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_key),
    );
    final image = await boundary.toImage(pixelRatio: 1.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final folder = Directory('build/previews')..createSync(recursive: true);
    await File(
      '${folder.path}/$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

/// Phone nav buttons have tooltips; the desktop sidebar shows labels.
Finder _nav(String label) => find.byTooltip(label).evaluate().isNotEmpty
    ? find.byTooltip(label).first
    : find.text(label).first;

void main() {
  setUpAll(() async {
    if (_capture) {
      await (FontLoader('Bricolage')
            ..addFont(rootBundle.load('assets/fonts/BricolageGrotesque.ttf')))
          .load();
      await (FontLoader('MaterialIcons')
            ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
          .load();
    }
  });
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(() => appSettings.theme = ThemeChoice.system);

  for (final (label, size) in [
    ('phone', const Size(390, 844)),
    ('desktop', const Size(1280, 860)),
  ]) {
    testWidgets('settings switch the whole app to night mode on $label', (
      tester,
    ) async {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final store = CommunityStore(persistDemo: false);
      addTearDown(store.dispose);
      await tester.pumpWidget(
        RepaintBoundary(key: _key, child: SkillSproutApp(store: store)),
      );
      await tester.pumpAndSettle();
      await _shot(tester, '$label-welcome-light');
      await tester.enterText(find.byType(TextFormField).first, 'Abigail');
      await tester.ensureVisible(find.text('Enter demo'));
      await tester.tap(find.text('Enter demo'));
      await tester.pumpAndSettle();
      await store.join('crochet', true);
      await tester.pumpAndSettle();
      await _shot(tester, '$label-home-light');
      await tester.tap(_nav('Communities'));
      await tester.pumpAndSettle();
      await _shot(tester, '$label-communities-light');

      await tester.tap(_nav('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);
      await _shot(tester, '$label-settings-light');
      await tester.tap(find.text('Night'));
      await tester.pumpAndSettle();
      expect(appSettings.theme, ThemeChoice.dark);
      expect(AppColors.isDark, isTrue);
      expect(
        Theme.of(tester.element(find.text('Appearance'))).brightness,
        Brightness.dark,
      );
      await _shot(tester, '$label-settings-dark');

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      // The page underneath kept its place and repainted in night colours.
      expect(find.text('Shared interests.\nCommon ground.').evaluate().isNotEmpty ||
          find.text('Shared interests. Common ground.').evaluate().isNotEmpty, isTrue);
      await _shot(tester, '$label-communities-dark');
      await tester.tap(find.text('Crochet').first);
      await tester.pumpAndSettle();
      await _shot(tester, '$label-crochet-dark');
      await tester.tap(find.byTooltip('Back').first);
      await tester.pumpAndSettle();
      await tester.tap(_nav('Home'));
      await tester.pumpAndSettle();
      await _shot(tester, '$label-home-dark');
      await tester.tap(_nav('People'));
      await tester.pumpAndSettle();
      await _shot(tester, '$label-people-dark');
      // A generated photo, so the gear card shows its image slot.
      final photo = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.drawRect(
          const Rect.fromLTWH(0, 0, 400, 300),
          Paint()..color = const Color(0xFFB0577A),
        );
        canvas.drawCircle(
          const Offset(200, 150),
          90,
          Paint()..color = const Color(0xFFF2D6CF),
        );
        final image = await recorder.endRecording().toImage(400, 300);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        return data!.buffer.asUint8List();
      });
      await store.createListing(
        hobbyId: 'crochet',
        title: 'Wool roving, three colours',
        description: 'Leftovers from a felting project.',
        kind: 'Trade',
        photo: photo,
      );
      await tester.tap(_nav('Gear'));
      await tester.pumpAndSettle();
      expect(find.text('Gear swap'), findsOneWidget);
      // Widget tests decode images lazily; finish that before the screenshot.
      await tester.runAsync(() async {
        for (final element in find.byType(Image).evaluate()) {
          await precacheImage((element.widget as Image).image, element);
        }
      });
      await tester.pumpAndSettle();
      await _shot(tester, '$label-gear-dark');
      await tester.tap(find.text('List an item'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Spare hooks');
      await tester.tap(find.text('Lend'));
      await tester.ensureVisible(find.text('List item'));
      await tester.pumpAndSettle();
      await _shot(tester, '$label-list-item-dark');
      await tester.tap(find.text('List item'));
      await tester.pumpAndSettle();
      expect(store.listings.first['title'], 'Spare hooks');
      expect(store.listings.first['kind'], 'Lend');

      await tester.tap(_nav('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daylight'));
      await tester.pumpAndSettle();
      expect(AppColors.isDark, isFalse);
      expect(tester.takeException(), isNull);
    });
  }
}
