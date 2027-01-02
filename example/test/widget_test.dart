import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:formio_kit/formio_kit.dart';
import 'package:formio_kit_example/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> bootStudio(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1000, 6000)
      ..devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const FormioShowcaseApp());
    await tester.pumpAndSettle();
  }

  testWidgets('FormioShowcaseApp boots in English LTR and switches to Arabic', (
    tester,
  ) async {
    // Simulate an Arabic host OS to prove English ('en') remains the strict
    // default boot language until explicitly toggled by the user.
    tester.platformDispatcher.localesTestValue = const <Locale>[
      Locale('ar', 'SA'),
    ];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await bootStudio(tester);

    expect(find.text('formio_kit Studio'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('formio_kit Studio'))),
      equals(TextDirection.ltr),
    );

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.text('استوديو formio_kit'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('استوديو formio_kit'))),
      equals(TextDirection.rtl),
    );
  });

  testWidgets('Enterprise form computes exact SAR totals, toggles read-only '
      'preview, and keeps input across language switches', (tester) async {
    await bootStudio(tester);

    expect(find.text('3751.50'), findsOneWidget);
    expect(find.text('562.73'), findsOneWidget);
    expect(find.text('4314.23'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Enter full name'),
      'Sara Alharbi',
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byIcon(Icons.cloud_done_outlined), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.text('الاسم الكامل'), findsOneWidget);
    expect(find.text('Sara Alharbi'), findsOneWidget);

    // Switch back to English, exercise API controls (decimal cycling + 422),
    // and toggle Read-only preview mode.
    await tester.tap(find.text('AR'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Decimals: String'));
    await tester.pumpAndSettle();
    expect(find.text('Decimals: Numbers Only'), findsOneWidget);

    await tester.ensureVisible(find.text('Payload: data'));
    await tester.tap(find.text('Payload: data'));
    await tester.pumpAndSettle();
    expect(find.text('Payload: Form.io Envelope'), findsOneWidget);

    await tester.ensureVisible(find.text('PATCH: includeNulls'));
    await tester.tap(find.text('PATCH: includeNulls'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'I confirm internal procurement policy (persistent: client-only)',
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Simulate HTTP 422'));
    await tester.tap(find.text('Simulate HTTP 422'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Server 422: Work email is already registered to another cost center.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Read-only preview'));
    await tester.pumpAndSettle();
    expect(find.text('Signed_Vendor_Quotation_2026.pdf'), findsOneWidget);
  });

  testWidgets('rounding-policy chip recalculates VAT live across all three '
      'legal modes and localizes to Arabic', (tester) async {
    await bootStudio(tester);

    // Commercial (ZATCA / tax-invoice) rounding is the default.
    expect(find.text('Rounding: Commercial'), findsOneWidget);
    expect(find.text('562.73'), findsOneWidget);
    expect(find.text('4314.23'), findsOneWidget);

    // Half-even (banker's): 562.725 is a tie and rounds to the even digit.
    await tester.tap(find.text('Rounding: Commercial'));
    await tester.pumpAndSettle();
    expect(find.text('Rounding: Half-even'), findsOneWidget);
    expect(find.text('562.72'), findsOneWidget);
    expect(find.text('4314.22'), findsOneWidget);

    // Truncation: excess digits are discarded toward zero.
    await tester.tap(find.text('Rounding: Half-even'));
    await tester.pumpAndSettle();
    expect(find.text('Rounding: Truncate'), findsOneWidget);
    expect(find.text('562.72'), findsOneWidget);

    // Back to commercial.
    await tester.tap(find.text('Rounding: Truncate'));
    await tester.pumpAndSettle();
    expect(find.text('Rounding: Commercial'), findsOneWidget);
    expect(find.text('562.73'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('التقريب: تجاري'), findsOneWidget);
  });

  testWidgets('currency chip switches the form-wide default currency live '
      'and localizes to Arabic', (tester) async {
    await bootStudio(tester);

    // Schema fields without a "currency" fall back to SAR (2 decimals).
    expect(find.text('Currency: SAR'), findsOneWidget);
    expect(find.text('562.73'), findsOneWidget);

    await tester.tap(find.text('Currency: SAR'));
    await tester.pumpAndSettle();
    expect(find.text('Currency: USD'), findsOneWidget);
    expect(find.text('562.73'), findsOneWidget);

    // Kuwaiti dinar uses 3 decimals (ISO 4217): 562.725 is exact, no tie.
    await tester.tap(find.text('Currency: USD'));
    await tester.pumpAndSettle();
    expect(find.text('Currency: KWD'), findsOneWidget);
    expect(find.text('562.725'), findsOneWidget);
    expect(find.text('4314.225'), findsOneWidget);

    // Japanese yen has no minor unit.
    await tester.tap(find.text('Currency: KWD'));
    await tester.pumpAndSettle();
    expect(find.text('Currency: JPY'), findsOneWidget);
    expect(find.text('563'), findsWidgets);

    await tester.tap(find.text('Currency: JPY'));
    await tester.pumpAndSettle();
    expect(find.text('Currency: SAR'), findsOneWidget);
    expect(find.text('562.73'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('العملة: SAR'), findsOneWidget);
  });

  testWidgets(
    '?a11y=1 query flag eagerly activates ARIA semantics on boot and AppBar toggle releases handle cleanly',
    semanticsEnabled: false,
    (tester) async {
      tester.view
        ..physicalSize = const Size(1000, 3000)
        ..devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // Default boot leaves lazy semantics mode active (zero eager handle).
      await tester.pumpWidget(
        FormioShowcaseApp(
          initialUri: Uri.parse('https://najiezzeldien.github.io/formio_kit/'),
        ),
      );
      await tester.pumpAndSettle();
      expect(SemanticsBinding.instance.semanticsEnabled, isFalse);

      // Booting with ?a11y=1 eagerly activates the full ARIA / Semantics tree.
      await tester.pumpWidget(
        FormioShowcaseApp(
          key: const ValueKey<String>('a11y_boot'),
          initialUri: Uri.parse(
            'https://najiezzeldien.github.io/formio_kit/?a11y=1',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(SemanticsBinding.instance.semanticsEnabled, isTrue);
      expect(
        find.byTooltip('Eager ARIA / Semantics tree: ON (?a11y=1)'),
        findsOneWidget,
      );

      // Tapping the AppBar accessibility toggle releases the handle cleanly.
      await tester.tap(
        find.byTooltip('Eager ARIA / Semantics tree: ON (?a11y=1)'),
      );
      await tester.pumpAndSettle();
      expect(SemanticsBinding.instance.semanticsEnabled, isFalse);
      expect(
        find.byTooltip('Enable eager ARIA / Semantics tree (?a11y=1)'),
        findsOneWidget,
      );
    },
  );

  testWidgets('every studio tab renders its showcase and theme toggles', (
    tester,
  ) async {
    await bootStudio(tester);

    await tester.tap(find.text('Wizard'));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'), findsOneWidget);

    await tester.tap(find.text('Custom UI'));
    await tester.pumpAndSettle();
    expect(find.text('5 / 5'), findsOneWidget);
    expect(find.byType(SegmentedButton<String>), findsOneWidget);

    // Exercise live presentation toggles (select, grid, file, gradient preset).
    await tester.tap(find.text('Anchored select'));
    await tester.pumpAndSettle();
    expect(find.text('Bottom-sheet select'), findsOneWidget);

    await tester.tap(find.text('Dropzone file'));
    await tester.pumpAndSettle();
    expect(find.text('Button file'), findsOneWidget);

    await tester.tap(find.text('M3 Default'));
    await tester.pumpAndSettle();
    expect(find.text('Gradient Enterprise'), findsOneWidget);

    await tester.tap(find.text('Viewer & JSON'));
    await tester.pumpAndSettle();
    expect(find.text('procurement@example.com'), findsOneWidget);
    expect(find.textContaining('gmail'), findsNothing);
    expect(find.text('Corporate Entity'), findsOneWidget);
    expect(find.text('Engineering & Architecture'), findsOneWidget);
    expect(find.text('Mobile & Flutter Guild'), findsOneWidget);
    expect(find.text('4,314.23 SAR'), findsOneWidget);
    expect(
      find.textContaining('Four Thousand Three Hundred Fourteen Saudi Riyals'),
      findsOneWidget,
    );

    await tester.tap(find.text('Raw data'));
    await tester.pumpAndSettle();
    expect(find.text('Work Email'), findsOneWidget);
    expect(find.byType(FormioSubmissionViewer), findsOneWidget);
  });

  testWidgets(
    'certifies zero RenderFlex overflows across 9 viewports in EN/AR and Light/Dark',
    (tester) async {
      const viewports = <Size>[
        Size(280, 653), // Galaxy Fold outer cover
        Size(320, 568), // Compact iPhone SE
        Size(375, 812), // Standard phone portrait
        Size(412, 915), // Large Android phone
        Size(673, 841), // Foldable unfolded portrait
        Size(768, 1024), // iPad Mini / 9.7" portrait
        Size(812, 375), // Phone landscape
        Size(1024, 1366), // iPad Pro 12.9" portrait
        Size(1440, 900), // Desktop / Web widescreen
      ];

      addTearDown(tester.view.reset);

      for (final size in viewports) {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1.0;

        await tester.pumpWidget(FormioShowcaseApp(key: ValueKey<Size>(size)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Toggle Dark Mode and Arabic RTL on compact & desktop viewports.
        if (size.width == 280 || size.width == 1440) {
          await tester.tap(find.byIcon(Icons.dark_mode_outlined));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.tap(find.text('EN'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    },
  );
}
