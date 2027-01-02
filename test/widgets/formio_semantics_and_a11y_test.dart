import 'dart:ui' show Tristate;

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/semantics.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:formio_kit/formio_kit.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapApp(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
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

SemanticsNode _rootSemanticsNode(WidgetTester tester) {
  for (final view in tester.binding.renderViews) {
    final root = view.owner?.semanticsOwner?.rootSemanticsNode;
    if (root != null) return root;
  }
  return tester.getSemantics(find.byType(MaterialApp));
}

bool _treeHasNodeMatching(
  SemanticsNode root,
  bool Function(SemanticsNode node, SemanticsData data) predicate,
) {
  final data = root.getSemanticsData();
  if (predicate(root, data)) {
    return true;
  }
  var found = false;
  root.visitChildren((child) {
    if (_treeHasNodeMatching(child, predicate)) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

void main() {
  group('FormioSemanticsScope.isRequestedByUri', () {
    test('detects truthy a11y and semantics query parameters', () {
      for (final raw in <String>[
        'https://najiezzeldien.github.io/formio_kit/?a11y=1',
        'https://najiezzeldien.github.io/formio_kit/?a11y=true',
        'https://najiezzeldien.github.io/formio_kit/?A11Y=YES',
        'https://najiezzeldien.github.io/formio_kit/?semantics=on',
        'https://najiezzeldien.github.io/formio_kit/#/wizard?a11y=1',
        'https://najiezzeldien.github.io/formio_kit/#/?semantics=true',
      ]) {
        expect(
          FormioSemanticsScope.isRequestedByUri(Uri.parse(raw)),
          isTrue,
          reason: raw,
        );
      }
    });

    test('returns false when absent or explicitly falsy', () {
      for (final raw in <String>[
        'https://najiezzeldien.github.io/formio_kit/',
        'https://najiezzeldien.github.io/formio_kit/?a11y=0',
        'https://najiezzeldien.github.io/formio_kit/?a11y=false',
        'https://najiezzeldien.github.io/formio_kit/?semantics=off',
        'https://najiezzeldien.github.io/formio_kit/#/wizard?a11y=0',
        'file:///Users/developer/app',
      ]) {
        expect(
          FormioSemanticsScope.isRequestedByUri(Uri.parse(raw)),
          isFalse,
          reason: raw,
        );
      }
    });
  });

  group('SemanticsHandle lifecycle & zero-leak disposal', () {
    final minimalSchema = FormioSchema.fromJson(const <String, Object?>{
      'components': <Map<String, Object?>>[
        <String, Object?>{
          'type': 'textfield',
          'key': 'name',
          'label': 'Full Name',
        },
      ],
    });

    testWidgets(
      'FormioSemanticsScope acquires handle only when enabled and disposes cleanly',
      semanticsEnabled: false,
      (tester) async {
        expect(SemanticsBinding.instance.semanticsEnabled, isFalse);

        await tester.pumpWidget(
          const FormioSemanticsScope(enabled: false, child: SizedBox.shrink()),
        );
        expect(SemanticsBinding.instance.semanticsEnabled, isFalse);

        await tester.pumpWidget(
          const FormioSemanticsScope(enabled: true, child: SizedBox.shrink()),
        );
        expect(SemanticsBinding.instance.semanticsEnabled, isTrue);

        // Toggling off immediately releases the SemanticsHandle.
        await tester.pumpWidget(
          const FormioSemanticsScope(enabled: false, child: SizedBox.shrink()),
        );
        expect(SemanticsBinding.instance.semanticsEnabled, isFalse);

        // Re-enabling and then unmounting also releases the handle with zero leak.
        await tester.pumpWidget(
          const FormioSemanticsScope(enabled: true, child: SizedBox.shrink()),
        );
        expect(SemanticsBinding.instance.semanticsEnabled, isTrue);

        await tester.pumpWidget(const SizedBox.shrink());
        expect(SemanticsBinding.instance.semanticsEnabled, isFalse);
      },
    );

    testWidgets(
      'FormioForm, FormioForm.sliver, and FormioSubmissionViewer honor eagerSemantics without leaking',
      semanticsEnabled: false,
      (tester) async {
        expect(SemanticsBinding.instance.semanticsEnabled, isFalse);

        await tester.pumpWidget(_wrapApp(FormioForm(schema: minimalSchema)));
        expect(SemanticsBinding.instance.semanticsEnabled, isFalse);

        await tester.pumpWidget(
          _wrapApp(FormioForm(schema: minimalSchema, eagerSemantics: true)),
        );
        expect(SemanticsBinding.instance.semanticsEnabled, isTrue);

        await tester.pumpWidget(
          _wrapApp(FormioForm(schema: minimalSchema, eagerSemantics: false)),
        );
        expect(SemanticsBinding.instance.semanticsEnabled, isFalse);

        await tester.pumpWidget(
          _wrapApp(
            CustomScrollView(
              slivers: <Widget>[
                FormioForm.sliver(schema: minimalSchema, eagerSemantics: true),
              ],
            ),
          ),
        );
        expect(SemanticsBinding.instance.semanticsEnabled, isTrue);

        await tester.pumpWidget(
          _wrapApp(
            FormioSubmissionViewer(
              schema: minimalSchema,
              data: const <String, Object?>{'name': 'Sara'},
              eagerSemantics: true,
            ),
          ),
        );
        expect(SemanticsBinding.instance.semanticsEnabled, isTrue);

        await tester.pumpWidget(const SizedBox.shrink());
        expect(SemanticsBinding.instance.semanticsEnabled, isFalse);
      },
    );
  });

  group('ARIA & VoiceOver/TalkBack semantics across components', () {
    testWidgets(
      'exposes field identifiers, labels, expanded dropdown states, date values, and live error validation',
      (tester) async {
        final schema = FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'textfield',
              'key': 'fullName',
              'label': 'Full Name',
              'validate': <String, Object?>{'required': true},
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'budget',
              'label': 'Approved Budget',
              'defaultValue': '1250.50',
            },
            <String, Object?>{
              'type': 'select',
              'key': 'department',
              'label': 'Department',
              'validate': <String, Object?>{'required': true},
              'data': <String, Object?>{
                'values': <Map<String, String>>[
                  <String, String>{'label': 'Engineering', 'value': 'eng'},
                  <String, String>{'label': 'Finance', 'value': 'fin'},
                ],
              },
            },
            <String, Object?>{
              'type': 'datetime',
              'key': 'startDate',
              'label': 'Start Date',
              'enableTime': false,
              'defaultValue': '2026-12-26',
            },
          ],
        });
        final controller = FormioController(schema: schema);
        addTearDown(controller.dispose);

        await tester.pumpWidget(_wrapApp(FormioForm(controller: controller)));
        await tester.pumpAndSettle();

        final root = _rootSemanticsNode(tester);

        // 1. Deterministic field identifier for E2E & browser agents.
        expect(
          _treeHasNodeMatching(
            root,
            (_, d) => d.identifier == 'formio_field_fullName',
          ),
          isTrue,
        );

        // 2. Decorative '*' required asterisk is excluded from spoken labels.
        expect(
          _treeHasNodeMatching(root, (_, d) => d.label.trim() == '*'),
          isFalse,
        );

        // 3. Select dropdown exposes label and aria-expanded=false when closed.
        expect(
          _treeHasNodeMatching(
            root,
            (_, d) =>
                d.label.contains('Department') &&
                d.flagsCollection.isExpanded == Tristate.isFalse,
          ),
          isTrue,
        );

        // Open anchored dropdown -> aria-expanded=true and options expose selected state.
        await tester.tap(find.text('Select an option'));
        await tester.pumpAndSettle();
        expect(
          _treeHasNodeMatching(
            root,
            (_, d) =>
                d.label.contains('Department') &&
                d.flagsCollection.isExpanded == Tristate.isTrue,
          ),
          isTrue,
        );

        await tester.tap(find.text('Engineering'));
        await tester.pumpAndSettle();
        expect(
          _treeHasNodeMatching(
            root,
            (_, d) =>
                d.label.contains('Department') && d.value == 'Engineering',
          ),
          isTrue,
        );
        expect(
          _treeHasNodeMatching(root, (_, d) => d.label == 'Clear Department'),
          isTrue,
        );

        // 4. DateTime exposes formatted value and clear action label.
        expect(
          _treeHasNodeMatching(
            root,
            (_, d) => d.label.contains('Start Date') && d.value == '2026/12/26',
          ),
          isTrue,
        );

        // 5. Validation marks invalid fields with SemanticsValidationResult.invalid & liveRegion error.
        controller.validateAll();
        await tester.pumpAndSettle();
        expect(
          _treeHasNodeMatching(
            root,
            (_, d) =>
                d.validationResult == SemanticsValidationResult.invalid &&
                d.label.contains('Full Name'),
          ),
          isTrue,
        );
        expect(
          _treeHasNodeMatching(
            root,
            (_, d) =>
                d.flagsCollection.isLiveRegion &&
                d.label.contains('Full Name is required.'),
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'Wizard exposes step selection semantics and preserves all values & active step across mid-flow EN <-> AR switch',
      (tester) async {
        FormioSchema buildWizard(bool arabic) {
          final base = FormioSchema.fromJson(const <String, Object?>{
            'display': 'wizard',
            'components': <Map<String, Object?>>[
              <String, Object?>{
                'type': 'panel',
                'key': 'p1',
                'title': 'Identity',
                'components': <Map<String, Object?>>[
                  <String, Object?>{
                    'type': 'textfield',
                    'key': 'fullName',
                    'label': 'Full Name',
                    'validate': <String, Object?>{'required': true},
                  },
                ],
              },
              <String, Object?>{
                'type': 'panel',
                'key': 'p2',
                'title': 'Compensation',
                'components': <Map<String, Object?>>[
                  <String, Object?>{
                    'type': 'currency',
                    'key': 'salary',
                    'label': 'Base Salary',
                  },
                ],
              },
            ],
          });
          if (!arabic) return base;
          return base.localize(const <String, String>{
            'Identity': 'الهوية',
            'Full Name': 'الاسم الكامل',
            'Compensation': 'الرواتب',
            'Base Salary': 'الراتب الأساسي',
          });
        }

        await tester.pumpWidget(
          _wrapApp(FormioForm(schema: buildWizard(false))),
        );
        await tester.pumpAndSettle();

        final root = _rootSemanticsNode(tester);
        expect(
          _treeHasNodeMatching(
            root,
            (_, d) =>
                d.label == '1. Identity' &&
                d.flagsCollection.isSelected == Tristate.isTrue,
          ),
          isTrue,
        );

        // Fill step 1 in English, advance to step 2, enter salary, then flip to Arabic RTL.
        await tester.enterText(find.byType(TextField), 'Naji Ezzeldien');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Step 2 of 2'), findsOneWidget);
        await tester.enterText(find.byType(TextField), '28500.50');
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          _wrapApp(
            FormioForm(schema: buildWizard(true)),
            locale: const Locale('ar'),
          ),
        );
        await tester.pumpAndSettle();

        // Active step (step 2) AND entered values on both steps stay 100% intact.
        expect(find.text('الخطوة 2 من 2'), findsOneWidget);
        expect(find.text('28500.50'), findsOneWidget);

        await tester.tap(find.text('السابق'));
        await tester.pumpAndSettle();
        expect(find.text('Naji Ezzeldien'), findsOneWidget);
      },
    );
  });
}
