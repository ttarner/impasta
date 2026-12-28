import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:impasta/baking_pan.dart';
import 'package:impasta/data/baking_pan_repository.dart';
import 'package:impasta/data/preferences_repository.dart';
import 'package:impasta/data/preset_repository.dart';
import 'package:impasta/home.dart';
import 'package:impasta/ingredients.dart';
import 'package:impasta/models/preset.dart';
import 'package:impasta/numbers.dart';
import 'package:impasta/theme.dart';
import 'package:sembast/sembast_memory.dart';

Future<void> pumpHome(WidgetTester tester, Size size,
    {String locale = 'it', double textScale = 1}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final db = (await tester.runAsync(
      () => newDatabaseFactoryMemory().openDatabase('test.db')))!;
  await tester.pumpWidget(MaterialApp(
    theme: buildAppTheme(),
    locale: Locale(locale),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Home(
      presetRepository: PresetRepository(db),
      bakingPanRepository: BakingPanRepository(db),
      preferencesRepository: PreferencesRepository(db),
      onLocaleChanged: (_) {},
    ),
  ));
  await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
  await tester.pumpAndSettle();
}

void main() {
  for (final size in const [
    Size(320, 568),
    Size(360, 640),
    Size(390, 844),
    Size(844, 390),
    Size(1440, 900),
  ]) {
    for (final locale in ['it', 'de', 'fr', 'ja', 'tr']) {
      testWidgets('no overflow and recipe on screen: $size $locale',
          (tester) async {
        await pumpHome(tester, size, locale: locale);
        final l10n = await AppLocalizations.delegate.load(Locale(locale));
        // Flour and oil are in the panel, inside the visible area.
        final oil = tester.getRect(find.text(l10n.oil).last);
        expect(oil.bottom, lessThanOrEqualTo(size.height));
        expect(find.text('299 g', findRichText: true), findsOneWidget);
      });
    }
  }

  testWidgets('survives large system text', (tester) async {
    await pumpHome(tester, const Size(360, 640), textScale: 1.5);
  });

  testWidgets('a typed percentage with a comma updates the value',
      (tester) async {
    await pumpHome(tester, const Size(390, 844));
    await tester.ensureVisible(find.text('2,4%'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2,4%'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '2,85');
    await tester.tap(find.text('Salva').last);
    await tester.pumpAndSettle();
    expect(find.text('2,85%'), findsOneWidget);
  });

  testWidgets('an empty pan form explains what is wrong', (tester) async {
    await pumpHome(tester, const Size(390, 844));
    await tester.tap(find.text('Aggiungi teglia'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aggiungi teglia').last);
    await tester.pumpAndSettle();
    expect(find.text('Inserisci un numero maggiore di 0'), findsNWidgets(2));
  });

  test('ingredients add up to the dough weight and keep percentages', () {
    final pan = BakingPan(shape: PanShape.rectangular, dim1: 40, dim2: 30);
    pan.counter.setNumber(2);
    for (final type in YeastType.values) {
      final i =
          pan.calculateIngredients(PercIngredients(), 0.46, yeastType: type);
      expect(i.total, closeTo(40 * 30 * 0.46 * 2, 0.001));
      expect(i.acqua / i.farina, closeTo(0.75, 1e-9));
      expect(i.sale / i.farina, closeTo(0.024, 1e-9));
      expect(i.lievito / i.farina,
          closeTo(type == YeastType.fresh ? 0.011 : 0.011 / 3, 1e-9));
    }
  });

  test('small amounts keep their decimals', () {
    expect(formatGrams(298.7, 'it'), '299');
    expect(formatGrams(3.29, 'it'), '3,3');
    expect(formatGrams(0.351, 'it'), '0,35');
    expect(formatGrams(9.97, 'it'), '10');
  });

  test('numbers parse with comma or dot', () {
    expect(parseNumber('28,5'), 28.5);
    expect(parseNumber('28.5'), 28.5);
    expect(parseNumber('0'), isNull);
    expect(parseNumber('0', allowZero: true), 0);
    expect(parseNumber(''), isNull);
  });

  test('preset notes can be cleared', () {
    final preset = Preset(
      name: 'a',
      createdAt: DateTime(2026),
      notes: 'old',
      waterPerc: 75,
      oilPerc: 6,
      saltPerc: 2.4,
      yeastPerc: 1.1,
      impastoRatio: 0.46,
    );
    expect(preset.copyWith(clearNotes: true).notes, isNull);
  });
}
