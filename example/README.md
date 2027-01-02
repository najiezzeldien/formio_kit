# formio_kit Studio (example)

An interactive, bilingual (`EN` LTR / `AR` RTL) showcase for
[`formio_kit`](https://pub.dev/packages/formio_kit). It renders real
Form.io JSON schemas natively on Android, iOS, Web (JS and WebAssembly), macOS,
Windows, and Linux, with no WebView and no native JavaScript engine.

| Enterprise form | Wizard validation | Arabic RTL viewer |
| :---: | :---: | :---: |
| ![Enterprise form](../screenshots/01_enterprise_form.webp) | ![Wizard validation](../screenshots/04_wizard_validation.webp) | ![Arabic RTL viewer](../screenshots/06_viewer_rtl_tafqeet.webp) |

## Run it

```sh
cd example
flutter pub get
flutter run                 # any connected device or emulator
flutter run -d chrome --wasm  # WebAssembly build in the browser
```

The app starts in English. Use the toolbar to switch language (`EN` / `AR`),
light / dark theme, adaptive / Cupertino visual style, and **eager `ARIA` /
`Semantics` tree mode** (`FormioSemanticsScope`) at runtime — or open the web
build with **`?a11y=1`** (or `?semantics=true`) to activate the full DOM `ARIA`
tree from frame zero for screen readers and AI browser agents.

## What each tab demonstrates

| Tab | Source | Highlights |
| :--- | :--- | :--- |
| **Enterprise** | [`demo_schemas.dart`](lib/demo_schemas.dart) → `enterpriseSchema` | Virtualized `FormioForm.sliver`, live **Editable vs. Read-Only** mode switch, **`FormioDecimalSerialization` cycling (`exactString` / `numbersOnly` / `jsonNumber`)**, **rounding-policy chip (`awayFromZero` → `halfEven` → `downwardTruncation`) that recalculates the VAT tie `562.725` live (`562.73` / `562.72` / `562.72`)**, **currency chip (`SAR` → `USD` → `KWD` → `JPY`) that sets the form-wide `defaultCurrencyCode` for schema fields without an explicit `"currency"` (ISO 4217 digits: `2`, `2`, `3`, `0`)**, **`PATCH: includeNulls` toggle**, **`persistent: "client-only"` policy checkbox**, **`toFormioSubmission()` envelope toggle**, one-tap **HTTP 422 server error simulation (`setFieldErrors` + auto-scroll)**, **async `onSubmit` loading lock**, remote `select` + cascading **`lazyLoad: true` + `filter` + `refreshOn`** sub-team select via `FormioNetworkAdapter`, Flatpickr `widget.type: "calendar"` textfield with HTML icon affix extraction, Form.io dynamic `logic` rule, JSONLogic conditional field, exact SAR VAT via `calculateValue`, `datagrid`, clickable `file` attachments via `FormioFileAdapter`, vector `signature`, and debounced draft auto-save. |
| **Wizard** | `wizardSchema` | Multi-page `display: "wizard"` with progress bar, SAR (2-decimal) & KWD (3-decimal ISO 4217, per-field `roundingMode: downwardTruncation` wallet policy) currency fields, `survey` evaluation matrix, per-step validation, step chips, and automatic scroll to the first invalid field. |
| **Custom UI** | [`star_rating_field.dart`](lib/star_rating_field.dart) + `customRegistrySchema` | Interactive **`FormioThemeData` live switcher** (`Anchored` vs. `Bottom-Sheet` selects, `Table` vs. `Card` DataGrids, `Dropzone` vs. `Button` file uploaders, and `M3 Default` vs. `Gradient Enterprise` panel headers/buttons) combined with `FormioComponentRegistry.withKeyBuilder` custom widgets. |
| **Viewer & JSON** | [`main.dart`](lib/main.dart) | Zero-latency `FormioSubmissionViewer` (raw fallback vs. schema-enriched mode, multi-pass calculated-field fallback, option labels, bilingual Tafqeet amount-in-words) plus a live JSON playground with multi-line JavaScript, `moment(...)`, and `tafqeet(...)` expressions. |

## Minimal integration

```dart
import 'package:formio_kit/formio_kit.dart';
import 'package:material_ui/material_ui.dart';

class InvoiceScreen extends StatelessWidget {
  const InvoiceScreen({required this.schemaJson, super.key});

  final String schemaJson;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FormioForm(
        schema: FormioSchema.fromJsonString(schemaJson),
        timezone: FormioTimezone.asiaRiyadh,
        showDefaultSubmitButton: true,
        onSubmit: (data) => debugPrint('$data'),
      ),
    );
  }
}
```

## Project layout

| File | Purpose |
| :--- | :--- |
| [`lib/main.dart`](lib/main.dart) | Studio shell: lazy tab mounting, locale/theme/style toggles, viewer and playground. |
| [`lib/demo_schemas.dart`](lib/demo_schemas.dart) | Cached bilingual Form.io schemas and sample submission data. |
| [`lib/demo_adapters.dart`](lib/demo_adapters.dart) | `DemoEnvironmentAdapters`: in-memory `FormioNetworkAdapter` and `FormioFileAdapter` with simulated latency. |
| [`lib/star_rating_field.dart`](lib/star_rating_field.dart) | Custom registry widget used by the Custom UI tab. |
| [`lib/l10n/`](lib/l10n/) | ARB localization bundles (`en`, `ar`) for the studio chrome. |
| [`test/widget_test.dart`](test/widget_test.dart) | Widget tests covering boot, language switching, SAR totals, and every tab. |
