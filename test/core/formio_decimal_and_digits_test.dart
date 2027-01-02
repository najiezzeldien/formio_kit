import 'package:flutter_test/flutter_test.dart';
import 'package:formio_kit/formio_kit.dart';

void main() {
  group('FormioDecimal & FormioCurrencyPreset', () {
    test('avoids binary floating-point drift on 0.1 + 0.2', () {
      final sum = FormioDecimal.parse('0.1') + FormioDecimal.parse('0.2');
      expect(sum, equals(FormioDecimal.parse('0.3')));
      expect(sum.format(), equals('0.3'));
    });

    test('applies ZATCA 2-decimal awayFromZero rounding for SAR', () {
      final vat = FormioDecimal.parse('1250.50') * FormioDecimal.parse('0.15');
      expect(vat.format(), equals('187.575'));
      expect(
        FormioCurrencyPreset.sar.format(vat),
        equals('1,250.50'.isEmpty ? '' : '187.58 SAR'),
      );

      final negativeHalf = FormioDecimal.parse('-10.005');
      expect(
        negativeHalf.format(
          decimalDigits: 2,
          roundingMode: FormioRoundingMode.awayFromZero,
        ),
        equals('-10.01'),
      );
    });

    test(
      'applies 3-decimal commercial rounding for 3-decimal ISO 4217 presets',
      () {
        final balance = FormioDecimal.parse('1540.7899');
        expect(
          FormioCurrencyPreset.fromCode('KWD').format(balance),
          equals('1,540.790 KWD'),
        );
        expect(
          FormioCurrencyPreset.lyd.format(balance),
          equals('1,540.790 LYD'),
        );
      },
    );

    test('applies downwardTruncation when explicitly selected for spendable wallets', () {
      final balance = FormioDecimal.parse('1540.7899');
      final walletPreset = FormioCurrencyPreset.fromCode(
        'SAR',
        overrideRoundingMode: FormioRoundingMode.downwardTruncation,
      );
      expect(walletPreset.format(balance), equals('1,540.78 SAR'));
      expect(
        FormioCurrencyPreset.fromCode(
          'KWD',
          overrideRoundingMode: FormioRoundingMode.downwardTruncation,
        ).format(balance),
        equals('1,540.789 KWD'),
      );
    });

    test(
      'normalizes Arabic-Indic and Eastern Arabic-Indic digits on parse',
      () {
        final parsed = FormioDecimal.parse('١٬٢٥٠٫٧٥');
        expect(parsed, equals(FormioDecimal.parse('1250.75')));
        expect(
          WesternDigitsNormalizer.normalize('٢٠٢٦/١٢/٢٣ - ۰۹:۴۵'),
          equals('2026/12/23 - 09:45'),
        );
      },
    );

    test(
      'rejects non-finite IEEE-754 doubles safely across VM, Web JS, and WASM',
      () {
        expect(FormioDecimal.tryParse(double.infinity), isNull);
        expect(FormioDecimal.tryParse(double.negativeInfinity), isNull);
        expect(FormioDecimal.tryParse(double.nan), isNull);

        final schema = FormioSchema.fromJson(<String, Object?>{
          'components': <Object?>[
            <String, Object?>{
              'type': 'number',
              'key': 'denominator',
              'defaultValue': 0,
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'ratio',
              'decimalLimit': double.infinity,
              'calculateValue': 'value = 100 / data.denominator;',
              'validate': <String, Object?>{'maxLength': double.infinity},
            },
          ],
        });
        final controller = FormioController(schema: schema);
        addTearDown(controller.dispose);
        expect(controller.toSubmissionMap()['ratio'], isNull);
      },
    );

    test('retires unused tab notifiers on updateSchema and stays allocation-free after dispose', () {
      final tabsSchema = FormioSchema.fromJson(<String, Object?>{
        'components': <Object?>[
          <String, Object?>{
            'type': 'tabs',
            'key': 'mainTabs',
            'components': <Object?>[
              <String, Object?>{
                'label': 'Tab A',
                'key': 'tabA',
                'components': <Object?>[],
              },
              <String, Object?>{
                'label': 'Tab B',
                'key': 'tabB',
                'components': <Object?>[],
              },
            ],
          },
        ],
      });
      final controller = FormioController(schema: tabsSchema);
      final tabsComp = tabsSchema.components.first;
      controller.setTabIndex(tabsComp, 1);
      expect(controller.tabIndexListenable(tabsComp).value, equals(1));

      controller.updateSchema(
        FormioSchema.fromJson(const <String, Object?>{
          'components': <Object?>[],
        }),
      );
      controller.dispose();

      // Reading listenables after dispose returns static allocation-free fallbacks.
      expect(controller.fieldListenable('orphanKey').value.value, isNull);
      expect(controller.nodeListenable(tabsComp).value.value, isNull);
      expect(controller.tabIndexListenable(tabsComp).value, equals(0));
    });

    test(
      'rejects non-finite IEEE-754 doubles safely across VM, Web JS, and WASM',
      () {
        expect(FormioDecimal.tryParse(double.infinity), isNull);
        expect(FormioDecimal.tryParse(double.negativeInfinity), isNull);
        expect(FormioDecimal.tryParse(double.nan), isNull);

        final schema = FormioSchema.fromJson(<String, Object?>{
          'components': <Object?>[
            <String, Object?>{
              'type': 'number',
              'key': 'denominator',
              'defaultValue': 0,
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'ratio',
              'decimalLimit': double.infinity,
              'calculateValue': 'value = 100 / data.denominator;',
              'validate': <String, Object?>{'maxLength': double.infinity},
            },
          ],
        });
        final controller = FormioController(schema: schema);
        addTearDown(controller.dispose);
        expect(controller.toSubmissionMap()['ratio'], isNull);
      },
    );

    test('retires unused tab notifiers on updateSchema and stays allocation-free after dispose', () {
      final tabsSchema = FormioSchema.fromJson(<String, Object?>{
        'components': <Object?>[
          <String, Object?>{
            'type': 'tabs',
            'key': 'mainTabs',
            'components': <Object?>[
              <String, Object?>{
                'label': 'Tab A',
                'key': 'tabA',
                'components': <Object?>[],
              },
              <String, Object?>{
                'label': 'Tab B',
                'key': 'tabB',
                'components': <Object?>[],
              },
            ],
          },
        ],
      });
      final controller = FormioController(schema: tabsSchema);
      final tabsComp = tabsSchema.components.first;
      controller.setTabIndex(tabsComp, 1);
      expect(controller.tabIndexListenable(tabsComp).value, equals(1));

      controller.updateSchema(
        FormioSchema.fromJson(const <String, Object?>{
          'components': <Object?>[],
        }),
      );
      controller.dispose();

      // Reading listenables after dispose returns static allocation-free fallbacks.
      expect(controller.fieldListenable('orphanKey').value.value, isNull);
      expect(controller.nodeListenable(tabsComp).value.value, isNull);
      expect(controller.tabIndexListenable(tabsComp).value, equals(0));
    });
  });

  group('FormioTimezone', () {
    test('converts UTC instant to Asia/Riyadh and Africa/Tripoli in Western digits', () {
      final utc = DateTime.parse('2026-12-23T22:30:00Z');
      expect(
        FormioTimezone.asiaRiyadh.formatDisplay(utc, includeTime: true),
        equals('2026/12/24 01:30'),
      );
      expect(
        FormioTimezone.africaTripoli.formatDisplay(utc, includeTime: true),
        equals('2026/12/24 00:30'),
      );
    });
  });
}
