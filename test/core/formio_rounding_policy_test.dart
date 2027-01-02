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
    home: Scaffold(body: child),
  );
}

FormioSchema _vatSchema({Map<String, Object?> vatExtra = const {}}) {
  return FormioSchema.fromJson(<String, Object?>{
    'components': <Map<String, Object?>>[
      <String, Object?>{
        'type': 'currency',
        'key': 'subtotal',
        'currency': 'SAR',
        'defaultValue': '3751.50',
      },
      <String, Object?>{
        'type': 'currency',
        'key': 'vat',
        'currency': 'SAR',
        'disabled': true,
        'calculateValue': 'value = data.subtotal * 0.15;',
        ...vatExtra,
      },
      <String, Object?>{
        'type': 'currency',
        'key': 'grand',
        'currency': 'SAR',
        'disabled': true,
        'calculateValue': 'value = data.subtotal + data.vat;',
      },
    ],
  });
}

void main() {
  group('FormioRoundingMode.tryParse', () {
    test('accepts canonical names and documented aliases', () {
      for (final alias in <String>[
        'awayFromZero',
        'halfUp',
        'HALF_UP',
        'commercial',
        'round-half-up',
      ]) {
        expect(
          FormioRoundingMode.tryParse(alias),
          FormioRoundingMode.awayFromZero,
          reason: alias,
        );
      }
      for (final alias in <String>[
        'halfEven',
        'bankers',
        'Bankers',
        'half_even',
      ]) {
        expect(
          FormioRoundingMode.tryParse(alias),
          FormioRoundingMode.halfEven,
          reason: alias,
        );
      }
      for (final alias in <String>[
        'downwardTruncation',
        'truncate',
        'Truncation',
        'toward zero',
        'round_down',
      ]) {
        expect(
          FormioRoundingMode.tryParse(alias),
          FormioRoundingMode.downwardTruncation,
          reason: alias,
        );
      }
    });

    test('returns null for empty, unknown, and non-string values', () {
      expect(FormioRoundingMode.tryParse(null), isNull);
      expect(FormioRoundingMode.tryParse(''), isNull);
      expect(FormioRoundingMode.tryParse('floor-ish'), isNull);
      expect(FormioRoundingMode.tryParse(42), isNull);
      expect(
        FormioRoundingMode.tryParse(FormioRoundingMode.halfEven),
        FormioRoundingMode.halfEven,
      );
    });
  });

  group('ISO 4217 currency presets', () {
    test('resolve official minor units (0, 2, 3, and 4 decimals)', () {
      const expected = <String, int>{
        'JPY': 0,
        'KRW': 0,
        'VND': 0,
        'SAR': 2,
        'USD': 2,
        'EUR': 2,
        'AED': 2,
        'QAR': 2,
        'EGP': 2,
        'GBP': 2,
        'LYD': 3,
        'KWD': 3,
        'BHD': 3,
        'OMR': 3,
        'JOD': 3,
        'TND': 3,
        'IQD': 3,
        'CLF': 4,
      };
      for (final entry in expected.entries) {
        expect(
          FormioCurrencyPreset.fromCode(entry.key).decimalDigits,
          entry.value,
          reason: entry.key,
        );
      }
      expect(FormioCurrencyPreset.minorUnitsOf('kwd'), 3);
      expect(FormioCurrencyPreset.minorUnitsOf('XYZ'), 2);
      expect(FormioCurrencyPreset.minorUnitsOf(null), 2);
    });

    test('a missing or blank currency resolves to the Saudi Riyal preset', () {
      expect(
        FormioCurrencyPreset.fromCode(null),
        same(FormioCurrencyPreset.sar),
      );
      expect(
        FormioCurrencyPreset.fromCode('  '),
        same(FormioCurrencyPreset.sar),
      );
      expect(FormioCurrencyPreset.sar.decimalDigits, 2);
      expect(
        FormioCurrencyPreset.sar.roundingMode,
        FormioRoundingMode.awayFromZero,
      );
      expect(
        FormioCurrencyPreset.lyd.roundingMode,
        FormioRoundingMode.awayFromZero,
      );
    });

    test('every built-in and ISO currency defaults to commercial rounding', () {
      for (final code in <String>['SAR', 'AED', 'KWD', 'USD', 'EUR', 'JPY']) {
        expect(
          FormioCurrencyPreset.fromCode(code).roundingMode,
          FormioRoundingMode.awayFromZero,
          reason: code,
        );
      }
      expect(
        FormioCurrencyPreset.fromCode(
          'SAR',
          overrideRoundingMode: FormioRoundingMode.downwardTruncation,
        ).roundingMode,
        FormioRoundingMode.downwardTruncation,
      );
    });

    test(
      'format symbols: prefix for \$ € £ ¥, suffix for alphabetic codes',
      () {
        final amount = FormioDecimal.parse('1234.5');
        expect(FormioCurrencyPreset.usd.format(amount), r'$1,234.50');
        expect(
          FormioCurrencyPreset.fromCode('GBP').format(amount),
          '£1,234.50',
        );
        expect(
          FormioCurrencyPreset.fromCode('AED').format(amount),
          '1,234.50 AED',
        );
        expect(
          FormioCurrencyPreset.fromCode('KWD').format(amount),
          '1,234.500 KWD',
        );
        expect(FormioCurrencyPreset.fromCode('JPY').format(amount), '¥1,235');
      },
    );

    test(
      'overrides compose and copyWith preserves identity when unchanged',
      () {
        final halfEvenJpy = FormioCurrencyPreset.fromCode(
          'JPY',
          overrideRoundingMode: FormioRoundingMode.halfEven,
        );
        expect(halfEvenJpy.format(FormioDecimal.parse('1234.5')), '¥1,234');
        expect(halfEvenJpy.format(FormioDecimal.parse('1235.5')), '¥1,236');

        final wide = FormioCurrencyPreset.fromCode(
          'SAR',
          overrideDecimalDigits: 4,
        );
        expect(wide.decimalDigits, 4);
        expect(
          identical(
            FormioCurrencyPreset.sar.copyWith(),
            FormioCurrencyPreset.sar,
          ),
          isTrue,
        );
        expect(
          FormioCurrencyPreset.fromCode('SAR', overrideDecimalDigits: 2),
          same(FormioCurrencyPreset.sar),
        );
        expect(halfEvenJpy, equals(halfEvenJpy.copyWith()));
        expect(halfEvenJpy.hashCode, halfEvenJpy.copyWith().hashCode);
      },
    );
  });

  group('FormioDecimal rounding mode matrix', () {
    FormioDecimal round(String input, FormioRoundingMode mode) =>
        FormioDecimal.parse(input).round(decimalDigits: 2, roundingMode: mode);

    test(
      'positive ties: commercial and banker\'s differ only on even digits',
      () {
        expect(
          round('562.725', FormioRoundingMode.awayFromZero).format(),
          '562.73',
        );
        expect(
          round('562.725', FormioRoundingMode.halfEven).format(),
          '562.72',
        );
        expect(
          round('562.725', FormioRoundingMode.downwardTruncation).format(),
          '562.72',
        );
        expect(
          round('562.735', FormioRoundingMode.awayFromZero).format(),
          '562.74',
        );
        expect(
          round('562.735', FormioRoundingMode.halfEven).format(),
          '562.74',
        );
        expect(
          round('562.735', FormioRoundingMode.downwardTruncation).format(),
          '562.73',
        );
      },
    );

    test('negative ties are symmetric around zero', () {
      expect(
        round('-562.725', FormioRoundingMode.awayFromZero).format(),
        '-562.73',
      );
      expect(
        round('-562.725', FormioRoundingMode.halfEven).format(),
        '-562.72',
      );
      expect(
        round('-562.725', FormioRoundingMode.downwardTruncation).format(),
        '-562.72',
      );
    });

    test('non-tie remainders: only truncation drops a value above .5', () {
      expect(round('1.239', FormioRoundingMode.awayFromZero).format(), '1.24');
      expect(round('1.239', FormioRoundingMode.halfEven).format(), '1.24');
      expect(
        round('1.239', FormioRoundingMode.downwardTruncation).format(),
        '1.23',
      );
    });
  });

  group('FormioComponentSchema rounding resolution', () {
    test('parses schema roundingMode aliases and ignores invalid values', () {
      FormioComponentSchema parse(Object? mode) =>
          FormioComponentSchema.fromJson(<String, Object?>{
            'type': 'currency',
            'key': 'amount',
            'currency': 'KWD',
            'roundingMode': mode,
          });
      expect(parse('bankers').roundingMode, FormioRoundingMode.halfEven);
      expect(
        parse('truncate').roundingMode,
        FormioRoundingMode.downwardTruncation,
      );
      expect(parse('halfUp').roundingMode, FormioRoundingMode.awayFromZero);
      expect(parse('nonsense').roundingMode, isNull);
      expect(parse(null).roundingMode, isNull);
    });

    test('precedence: field > form default > preset default', () {
      final plain = FormioComponentSchema.fromJson(const <String, Object?>{
        'type': 'currency',
        'key': 'a',
        'currency': 'SAR',
      });
      final explicit = FormioComponentSchema.fromJson(const <String, Object?>{
        'type': 'currency',
        'key': 'b',
        'currency': 'SAR',
        'roundingMode': 'halfUp',
      });
      expect(plain.resolveRoundingMode(), FormioRoundingMode.awayFromZero);
      expect(
        plain.resolveRoundingMode(fallback: FormioRoundingMode.halfEven),
        FormioRoundingMode.halfEven,
      );
      expect(
        explicit.resolveRoundingMode(fallback: FormioRoundingMode.halfEven),
        FormioRoundingMode.awayFromZero,
      );
      expect(
        plain
            .resolveCurrencyPreset(
              fallbackRoundingMode: FormioRoundingMode.downwardTruncation,
            )
            .roundingMode,
        FormioRoundingMode.downwardTruncation,
      );
    });

    test('roundingMode survives localize()', () {
      final node = FormioComponentSchema.fromJson(const <String, Object?>{
        'type': 'currency',
        'key': 'a',
        'label': 'Amount',
        'roundingMode': 'halfEven',
      }).localize(const <String, String>{'Amount': 'المبلغ'});
      expect(node.label, 'المبلغ');
      expect(node.roundingMode, FormioRoundingMode.halfEven);
    });
  });

  group('FormioController rounding policy', () {
    test(
      'per-field policy: commercial, banker\'s, and truncation side by side',
      () {
        final schema = FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'currency',
              'key': 'base',
              'currency': 'SAR',
              'defaultValue': '3751.50',
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'vatCommercial',
              'currency': 'SAR',
              'calculateValue': 'value = data.base * 0.15;',
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'vatBankers',
              'currency': 'SAR',
              'roundingMode': 'halfEven',
              'calculateValue': 'value = data.base * 0.15;',
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'vatTruncated',
              'currency': 'SAR',
              'roundingMode': 'downwardTruncation',
              'calculateValue': 'value = data.base * 0.15;',
            },
          ],
        });
        final controller = FormioController(schema: schema);
        addTearDown(controller.dispose);

        final data = controller.toSubmissionMap();
        expect(data['vatCommercial'], '562.73');
        expect(data['vatBankers'], '562.72');
        expect(data['vatTruncated'], '562.72');
      },
    );

    test('defaultRoundingMode applies to unset fields; field-level wins', () {
      final controller = FormioController(
        schema: _vatSchema(),
        defaultRoundingMode: FormioRoundingMode.halfEven,
      );
      addTearDown(controller.dispose);
      expect(controller.getValue('vat'), '562.72');
      expect(controller.getValue('grand'), '4314.22');

      final pinned = FormioController(
        schema: _vatSchema(
          vatExtra: const <String, Object?>{'roundingMode': 'halfUp'},
        ),
        defaultRoundingMode: FormioRoundingMode.downwardTruncation,
      );
      addTearDown(pinned.dispose);
      expect(pinned.getValue('vat'), '562.73');
      expect(pinned.getValue('grand'), '4314.23');
    });

    test(
      'switching defaultRoundingMode recalculates, notifies, and is idempotent',
      () {
        final controller = FormioController(schema: _vatSchema());
        addTearDown(controller.dispose);
        var notifications = 0;
        controller.addListener(() => notifications++);
        expect(controller.getValue('vat'), '562.73');

        controller.defaultRoundingMode = FormioRoundingMode.halfEven;
        expect(controller.defaultRoundingMode, FormioRoundingMode.halfEven);
        expect(controller.getValue('vat'), '562.72');
        expect(controller.getValue('grand'), '4314.22');
        expect(notifications, 1);

        controller.defaultRoundingMode = FormioRoundingMode.halfEven;
        expect(notifications, 1, reason: 'unchanged policy must not notify');

        controller.defaultRoundingMode = null;
        expect(controller.getValue('vat'), '562.73');
        expect(controller.getValue('grand'), '4314.23');
        expect(notifications, 2);
      },
    );

    test(
      'policy is honored by JSON serialization and stays safe after dispose',
      () {
        final controller = FormioController(
          schema: _vatSchema(),
          defaultRoundingMode: FormioRoundingMode.halfEven,
          decimalSerialization: FormioDecimalSerialization.jsonNumber,
        );
        expect(controller.toSubmissionMap()['vat'], 562.72);
        expect(
          controller.roundingModeFor(
            controller.schema.components.firstWhere((c) => c.key == 'vat'),
          ),
          FormioRoundingMode.halfEven,
        );
        controller.dispose();
        controller.defaultRoundingMode = FormioRoundingMode.awayFromZero;
        expect(controller.defaultRoundingMode, FormioRoundingMode.awayFromZero);
      },
    );

    test('zero-decimal JPY, three-decimal KWD, and negative amounts', () {
      FormioController build(String code, String base, {String? mode}) {
        return FormioController(
          schema: FormioSchema.fromJson(<String, Object?>{
            'components': <Map<String, Object?>>[
              <String, Object?>{
                'type': 'currency',
                'key': 'base',
                'currency': code,
                'defaultValue': base,
              },
              <String, Object?>{
                'type': 'currency',
                'key': 'out',
                'currency': code,
                'calculateValue': 'value = data.base * 1;',
                'roundingMode': ?mode,
              },
            ],
          }),
        );
      }

      final jpyCommercial = build('JPY', '1234.5');
      final jpyBankers = build('JPY', '1234.5', mode: 'bankers');
      final kwd = build('KWD', '10.0005', mode: 'truncate');
      final negative = build('SAR', '-2.665', mode: 'halfEven');
      final negativeCommercial = build('SAR', '-2.665');
      for (final c in <FormioController>[
        jpyCommercial,
        jpyBankers,
        kwd,
        negative,
        negativeCommercial,
      ]) {
        addTearDown(c.dispose);
      }

      expect(jpyCommercial.getValue('out'), '1235');
      expect(jpyBankers.getValue('out'), '1234');
      expect(kwd.getValue('out'), '10.000');
      expect(negative.getValue('out'), '-2.66');
      expect(negativeCommercial.getValue('out'), '-2.67');
    });

    test('fixed-decimal number fields honor rounding policy too', () {
      FormioController build(String? mode) => FormioController(
        schema: FormioSchema.fromJson(<String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'number',
              'key': 'src',
              'defaultValue': '2.665',
            },
            <String, Object?>{
              'type': 'number',
              'key': 'out',
              'decimalLimit': 2,
              'calculateValue': 'value = data.src * 1;',
              'roundingMode': ?mode,
            },
          ],
        }),
      );
      final commercial = build(null);
      final bankers = build('bankers');
      addTearDown(commercial.dispose);
      addTearDown(bankers.dispose);
      expect(commercial.getValue('out'), '2.67');
      expect(bankers.getValue('out'), '2.66');
    });

    test('row-level DataGrid calculations follow the same policy', () {
      final schema = FormioSchema.fromJson(const <String, Object?>{
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'datagrid',
            'key': 'lines',
            'components': <Map<String, Object?>>[
              <String, Object?>{
                'type': 'currency',
                'key': 'net',
                'currency': 'SAR',
                'defaultValue': '3751.50',
              },
              <String, Object?>{
                'type': 'currency',
                'key': 'vat',
                'currency': 'SAR',
                'calculateValue': 'value = row.net * 0.15;',
              },
            ],
          },
        ],
      });
      final controller = FormioController(
        schema: schema,
        defaultRoundingMode: FormioRoundingMode.halfEven,
      );
      addTearDown(controller.dispose);
      final rows =
          controller.toSubmissionMap()['lines']! as List<Map<String, Object?>>;
      expect(rows.single['vat'], '562.72');
    });
  });

  group('Expressions and amount in words', () {
    test('JS toFixed and JSONLogic round accept an optional rounding mode', () {
      expect(
        const JsonLogicEvaluator().evaluate(<String, Object?>{
          'round': <Object?>['2.665', 2, 'halfEven'],
        }, const <String, Object?>{}),
        '2.66',
      );
      expect(
        const JsonLogicEvaluator().evaluate(<String, Object?>{
          'round': <Object?>['2.665', 2],
        }, const <String, Object?>{}),
        '2.67',
      );

      final controller = FormioController(
        schema: FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'number',
              'key': 'src',
              'defaultValue': '2.665',
            },
            <String, Object?>{
              'type': 'textfield',
              'key': 'bankers',
              'calculateValue': "value = data.src.toFixed(2, 'bankers');",
            },
            <String, Object?>{
              'type': 'textfield',
              'key': 'commercial',
              'calculateValue': 'value = data.src.toFixed(2);',
            },
          ],
        }),
      );
      addTearDown(controller.dispose);
      expect(controller.getValue('bankers'), '2.66');
      expect(controller.getValue('commercial'), '2.67');
    });

    test('Tafqeet spells the same amount the policy displays', () {
      final commercial = FormioTafqeet.format(
        '562.725',
        currencyCode: 'SAR',
        locale: 'en',
      );
      final bankers = FormioTafqeet.format(
        '562.725',
        currencyCode: 'SAR',
        locale: 'en',
        roundingMode: FormioRoundingMode.halfEven,
      );
      expect(
        commercial,
        FormioTafqeet.format('562.73', currencyCode: 'SAR', locale: 'en'),
      );
      expect(
        bankers,
        FormioTafqeet.format('562.72', currencyCode: 'SAR', locale: 'en'),
      );
      expect(commercial, isNot(equals(bankers)));
    });

    test(
      'Tafqeet spells GCC, MENA, and global ISO 4217 currencies accurately',
      () {
        expect(
          FormioTafqeet.format('1250.500', currencyCode: 'KWD', locale: 'ar'),
          'فقط ألف ومائتان وخمسون ديناراً كويتياً وخمسمائة فلس لا غير',
        );
        expect(
          FormioTafqeet.format('1250.500', currencyCode: 'KWD', locale: 'en'),
          'One Thousand Two Hundred Fifty Kuwaiti Dinars and Five Hundred Fils Only',
        );
        expect(
          FormioTafqeet.format('10.05', currencyCode: 'OMR', locale: 'ar'),
          'فقط عشرة ريالات عمانية وخمسون بيسة لا غير',
        );
        expect(
          FormioTafqeet.format('25.75', currencyCode: 'AED', locale: 'ar'),
          'فقط خمسة وعشرون درهماً إماراتياً وخمسة وسبعون فلساً لا غير',
        );
        expect(
          FormioTafqeet.format('1235', currencyCode: 'JPY', locale: 'ar'),
          'فقط ألف ومائتان وخمسة وثلاثون يناً يابانياً لا غير',
        );
        expect(
          FormioTafqeet.format('1235', currencyCode: 'JPY', locale: 'en'),
          'One Thousand Two Hundred Thirty-Five Japanese Yen Only',
        );
        expect(
          FormioTafqeet.format('1.01', currencyCode: 'GBP', locale: 'en'),
          'One British Pound and One Penny Only',
        );
        expect(
          FormioTafqeet.format('2.25', currencyCode: 'GBP', locale: 'en'),
          'Two British Pounds and Twenty-Five Pence Only',
        );
      },
    );

    test(
      'Tafqeet spells GCC, MENA, and global ISO 4217 currencies accurately',
      () {
        expect(
          FormioTafqeet.format('1250.500', currencyCode: 'KWD', locale: 'ar'),
          'فقط ألف ومائتان وخمسون ديناراً كويتياً وخمسمائة فلس لا غير',
        );
        expect(
          FormioTafqeet.format('1250.500', currencyCode: 'KWD', locale: 'en'),
          'One Thousand Two Hundred Fifty Kuwaiti Dinars and Five Hundred Fils Only',
        );
        expect(
          FormioTafqeet.format('10.05', currencyCode: 'OMR', locale: 'ar'),
          'فقط عشرة ريالات عمانية وخمسون بيسة لا غير',
        );
        expect(
          FormioTafqeet.format('25.75', currencyCode: 'AED', locale: 'ar'),
          'فقط خمسة وعشرون درهماً إماراتياً وخمسة وسبعون فلساً لا غير',
        );
        expect(
          FormioTafqeet.format('1235', currencyCode: 'JPY', locale: 'ar'),
          'فقط ألف ومائتان وخمسة وثلاثون يناً يابانياً لا غير',
        );
        expect(
          FormioTafqeet.format('1235', currencyCode: 'JPY', locale: 'en'),
          'One Thousand Two Hundred Thirty-Five Japanese Yen Only',
        );
        expect(
          FormioTafqeet.format('1.01', currencyCode: 'GBP', locale: 'en'),
          'One British Pound and One Penny Only',
        );
        expect(
          FormioTafqeet.format('2.25', currencyCode: 'GBP', locale: 'en'),
          'Two British Pounds and Twenty-Five Pence Only',
        );
      },
    );
  });

  group('Widgets honor the rounding policy', () {
    testWidgets(
      'FormioForm(defaultRoundingMode) renders and live-updates VAT',
      (tester) async {
        final schema = _vatSchema();
        Widget build(FormioRoundingMode? mode) =>
            _wrapApp(FormioForm(schema: schema, defaultRoundingMode: mode));

        await tester.pumpWidget(build(null));
        await tester.pumpAndSettle();
        expect(find.text('562.73'), findsOneWidget);
        expect(find.text('4314.23'), findsOneWidget);

        await tester.pumpWidget(build(FormioRoundingMode.halfEven));
        await tester.pumpAndSettle();
        expect(find.text('562.72'), findsOneWidget);
        expect(find.text('4314.22'), findsOneWidget);

        await tester.pumpWidget(build(FormioRoundingMode.downwardTruncation));
        await tester.pumpAndSettle();
        expect(find.text('562.72'), findsOneWidget);

        await tester.pumpWidget(build(null));
        await tester.pumpAndSettle();
        expect(find.text('562.73'), findsOneWidget);
      },
    );

    testWidgets(
      'FormioSubmissionViewer derives missing totals with the same policy',
      (tester) async {
        final schema = _vatSchema();
        const data = <String, Object?>{'subtotal': '3751.50'};

        Widget build(FormioRoundingMode? mode) => _wrapApp(
          SingleChildScrollView(
            child: FormioSubmissionViewer(
              schema: schema,
              data: data,
              defaultRoundingMode: mode,
            ),
          ),
        );

        await tester.pumpWidget(build(null));
        await tester.pumpAndSettle();
        expect(find.text('562.73 SAR'), findsOneWidget);
        expect(find.text('4,314.23 SAR'), findsOneWidget);

        await tester.pumpWidget(build(FormioRoundingMode.halfEven));
        await tester.pumpAndSettle();
        expect(find.text('562.72 SAR'), findsOneWidget);
        expect(find.text('4,314.22 SAR'), findsOneWidget);
      },
    );

    testWidgets('viewer: explicit field roundingMode beats the form default', (
      tester,
    ) async {
      final schema = _vatSchema(
        vatExtra: const <String, Object?>{'roundingMode': 'downwardTruncation'},
      );
      await tester.pumpWidget(
        _wrapApp(
          SingleChildScrollView(
            child: FormioSubmissionViewer(
              schema: schema,
              data: const <String, Object?>{'subtotal': '3751.50'},
              defaultRoundingMode: FormioRoundingMode.awayFromZero,
              showCurrencyInWords: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('562.72 SAR'), findsOneWidget);
    });
  });
}
