import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:formio_kit/formio_kit.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapApp(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      FormioLocalizationsDelegate.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

FormioSchema _schema() {
  return FormioSchema.fromJson(const <String, Object?>{
    'components': <Map<String, Object?>>[
      <String, Object?>{
        'type': 'currency',
        'key': 'unset',
        'calculateValue': 'value = 10 / 3;',
      },
      <String, Object?>{
        'type': 'currency',
        'key': 'explicitUsd',
        'currency': 'USD',
        'calculateValue': 'value = 10 / 3;',
      },
    ],
  });
}

void main() {
  group('FormioComponentSchema currency resolution', () {
    const unset = FormioComponentSchema(type: 'currency', key: 'a');
    const usd = FormioComponentSchema(
      type: 'currency',
      key: 'b',
      currencyCode: 'USD',
    );

    test('field code beats the form default, which beats SAR', () {
      expect(unset.resolveCurrencyCode(), 'SAR');
      expect(unset.resolveCurrencyCode(fallback: ' kwd '), 'KWD');
      expect(unset.resolveCurrencyCode(fallback: '   '), 'SAR');
      expect(usd.resolveCurrencyCode(fallback: 'KWD'), 'USD');
    });

    test('presets follow the resolved code (digits, symbol, rounding)', () {
      final kwd = unset.resolveCurrencyPreset(fallbackCurrencyCode: 'KWD');
      expect(kwd.code, 'KWD');
      expect(kwd.decimalDigits, 3);
      expect(
        usd.resolveCurrencyPreset(fallbackCurrencyCode: 'KWD').code,
        'USD',
      );
      expect(unset.resolveCurrencyPreset().code, 'SAR');
      expect(
        unset
            .resolveCurrencyPreset(
              fallbackCurrencyCode: 'AED',
              fallbackRoundingMode: FormioRoundingMode.halfEven,
            )
            .roundingMode,
        FormioRoundingMode.halfEven,
      );
    });

    test('normalizeCode trims, upper-cases, and maps blanks to null', () {
      expect(FormioCurrencyPreset.normalizeCode(' jpy '), 'JPY');
      expect(FormioCurrencyPreset.normalizeCode(''), isNull);
      expect(FormioCurrencyPreset.normalizeCode(null), isNull);
    });
  });

  group('FormioController.defaultCurrencyCode', () {
    test('defaults to SAR and applies only to fields without a currency', () {
      final controller = FormioController(schema: _schema());
      addTearDown(controller.dispose);
      expect(controller.defaultCurrencyCode, isNull);
      expect(controller.getValue('unset'), '3.33');
      expect(controller.getValue('explicitUsd'), '3.33');
    });

    test('a form default selects ISO 4217 digits for unset fields', () {
      final controller = FormioController(
        schema: _schema(),
        defaultCurrencyCode: 'kwd',
      );
      addTearDown(controller.dispose);
      expect(controller.defaultCurrencyCode, 'KWD');
      expect(controller.getValue('unset'), '3.333');
      expect(controller.getValue('explicitUsd'), '3.33');
      expect(
        controller.currencyCodeFor(
          const FormioComponentSchema(type: 'currency', key: 'z'),
        ),
        'KWD',
      );
    });

    test('changing the default recalculates instantly and notifies', () {
      final controller = FormioController(schema: _schema());
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.defaultCurrencyCode = 'JPY';
      expect(controller.getValue('unset'), '3');
      expect(notifications, 1);

      controller.defaultCurrencyCode = ' jpy ';
      expect(notifications, 1, reason: 'normalized value is unchanged');

      controller.defaultCurrencyCode = null;
      expect(controller.getValue('unset'), '3.33');
      expect(controller.toSubmissionMap()['unset'], '3.33');
    });

    test('assigning after dispose is a safe no-op', () {
      final controller = FormioController(schema: _schema())..dispose();
      expect(() => controller.defaultCurrencyCode = 'USD', returnsNormally);
    });
  });

  group('FormioCurrencyPreset.fallbackCode (application-wide default)', () {
    tearDown(() => FormioCurrencyPreset.fallbackCode = null);

    test('is SAR until configured and restores on null or blank', () {
      expect(FormioCurrencyPreset.fallbackCode, 'SAR');
      FormioCurrencyPreset.fallbackCode = ' usd ';
      expect(FormioCurrencyPreset.fallbackCode, 'USD');
      FormioCurrencyPreset.fallbackCode = '  ';
      expect(FormioCurrencyPreset.fallbackCode, 'SAR');
    });

    test('drives presets, schema resolution, and controllers', () {
      FormioCurrencyPreset.fallbackCode = 'KWD';
      expect(FormioCurrencyPreset.fromCode(null).code, 'KWD');
      expect(FormioCurrencyPreset.fromCode('').decimalDigits, 3);
      expect(
        const FormioComponentSchema(
          type: 'currency',
          key: 'a',
        ).resolveCurrencyCode(),
        'KWD',
      );
      final controller = FormioController(schema: _schema());
      addTearDown(controller.dispose);
      expect(controller.getValue('unset'), '3.333');
      expect(controller.getValue('explicitUsd'), '3.33');
    });

    test('the form default still beats the application-wide default', () {
      FormioCurrencyPreset.fallbackCode = 'KWD';
      final controller = FormioController(
        schema: _schema(),
        defaultCurrencyCode: 'JPY',
      );
      addTearDown(controller.dispose);
      expect(controller.getValue('unset'), '3');
    });
  });

  group('Expressions follow the form-level policy', () {
    FormioSchema schema() => FormioSchema.fromJson(const <String, Object?>{
      'components': <Map<String, Object?>>[
        <String, Object?>{
          'type': 'number',
          'key': 'src',
          'defaultValue': '2.665',
        },
        <String, Object?>{
          'type': 'textfield',
          'key': 'fixed',
          'calculateValue': 'value = data.src.toFixed(2);',
        },
        <String, Object?>{
          'type': 'textfield',
          'key': 'fixedCommercial',
          'calculateValue': "value = data.src.toFixed(2, 'commercial');",
        },
        <String, Object?>{
          'type': 'textfield',
          'key': 'wordsDefault',
          'calculateValue': "value = tafqeet(10, '', 'en');",
        },
        <String, Object?>{
          'type': 'textfield',
          'key': 'wordsUsd',
          'calculateValue': "value = tafqeet(10, 'usd', 'en');",
        },
      ],
    });

    String words(String code) =>
        FormioTafqeet.format('10', currencyCode: code, locale: 'en');

    test('toFixed(digits) uses defaultRoundingMode; an explicit mode wins', () {
      final plain = FormioController(schema: schema());
      final bankers = FormioController(
        schema: schema(),
        defaultRoundingMode: FormioRoundingMode.halfEven,
      );
      addTearDown(plain.dispose);
      addTearDown(bankers.dispose);
      expect(plain.getValue('fixed'), '2.67');
      expect(bankers.getValue('fixed'), '2.66');
      expect(bankers.getValue('fixedCommercial'), '2.67');
    });

    test('tafqeet(amount) uses defaultCurrencyCode; an explicit code wins', () {
      final plain = FormioController(schema: schema());
      final kwd = FormioController(
        schema: schema(),
        defaultCurrencyCode: 'kwd',
      );
      addTearDown(plain.dispose);
      addTearDown(kwd.dispose);
      expect(plain.getValue('wordsDefault'), words('SAR'));
      expect(kwd.getValue('wordsDefault'), words('KWD'));
      expect(kwd.getValue('wordsUsd'), words('USD'));
      kwd.defaultCurrencyCode = null;
      expect(kwd.getValue('wordsDefault'), words('SAR'));
    });
  });

  group('Widgets honor defaultCurrencyCode', () {
    testWidgets('FormioSubmissionViewer formats unset currency fields', (
      tester,
    ) async {
      final schema = FormioSchema.fromJson(const <String, Object?>{
        'components': <Map<String, Object?>>[
          <String, Object?>{'type': 'currency', 'key': 'amount'},
        ],
      });
      Widget build(String? code) => _wrapApp(
        FormioSubmissionViewer(
          schema: schema,
          data: const <String, Object?>{'amount': '1234.5'},
          defaultCurrencyCode: code,
        ),
      );

      await tester.pumpWidget(build(null));
      await tester.pumpAndSettle();
      expect(find.text('1,234.50 SAR'), findsOneWidget);

      await tester.pumpWidget(build('USD'));
      await tester.pumpAndSettle();
      expect(find.text(r'$1,234.50'), findsOneWidget);

      await tester.pumpWidget(build('kwd'));
      await tester.pumpAndSettle();
      expect(find.text('1,234.500 KWD'), findsOneWidget);
    });

    testWidgets('FormioForm live-updates the internal controller', (
      tester,
    ) async {
      Widget build(String? code) => _wrapApp(
        SizedBox(
          height: 600,
          child: FormioForm(schema: _schema(), defaultCurrencyCode: code),
        ),
      );
      await tester.pumpWidget(build(null));
      await tester.pumpAndSettle();
      expect(find.text('3.33'), findsNWidgets(2));

      await tester.pumpWidget(build('KWD'));
      await tester.pumpAndSettle();
      expect(find.text('3.333'), findsOneWidget);
      expect(find.text('3.33'), findsOneWidget);
    });
  });
}
