# formio_kit

[![Pub Version](https://img.shields.io/pub/v/formio_kit.svg)](https://pub.dev/packages/formio_kit)
[![CI](https://github.com/najiezzeldien/formio_kit/actions/workflows/ci.yml/badge.svg)](https://github.com/najiezzeldien/formio_kit/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache%202.0-teal.svg)](https://opensource.org/licenses/Apache-2.0)
[![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS%20%7C%20Web%20%7C%20macOS%20%7C%20Windows%20%7C%20Linux-blue)](https://pub.dev/packages/formio_kit)
[![Live Studio](https://img.shields.io/badge/Live%20Studio-WebAssembly-0284c7?logo=flutter)](https://najiezzeldien.github.io/formio_kit/)
[![Sponsor](https://img.shields.io/badge/Sponsor-%E2%99%A5%20najiezzeldien-ea4aaa?logo=githubsponsors)](https://github.com/sponsors/najiezzeldien)

High-performance, design-system-agnostic **Form.io** dynamic form renderer, multi-step wizard engine, pure-Dart **JSONLogic** & expression evaluator, and zero-latency submission viewer for Flutter.

Originally architected and maintained by **Naji Ezzeldien ([@najiezzeldien](https://github.com/najiezzeldien))**.

| Native enterprise form | Exact SAR VAT math | Wizard validation |
| :---: | :---: | :---: |
| ![Enterprise Form.io form](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/01_enterprise_form.webp) | ![Exact SAR VAT calculation](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/03_exact_sar_vat.webp) | ![Wizard validation](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/04_wizard_validation.webp) |
| **JSONLogic conditionals** | **Custom registry (dark)** | **Arabic RTL viewer + Tafqeet** |
| ![JSONLogic conditional field](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/02_jsonlogic_conditional.webp) | ![Custom component registry in dark mode](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/05_custom_registry_dark.webp) | ![Arabic RTL submission viewer](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/06_viewer_rtl_tafqeet.webp) |
| **Selectable rounding policy** | **Form-wide default currency** | |
| ![Half-even (banker's) rounding switches VAT 562.725 from 562.73 to 562.72](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/07_rounding_policy.webp) | ![defaultCurrencyCode set to KWD renders fields without a currency with 3 decimals](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/08_default_currency.webp) | |

---

## Why `formio_kit`?

| Capability | Legacy Form.io Packages | `formio_kit` |
| :--- | :--- | :--- |
| **Rebuild Complexity** | Full-tree `setState` on every keystroke | **`O(1)` Granular Field Notifiers** (only affected fields rebuild) |
| **Long-Form Memory** | Eager `Column` mounting every widget | **Virtualized `FormioForm.sliver`** (`SliverList.builder`) |
| **Android 15/16 & WebAssembly** | Blocked by native `flutter_js` QuickJS C binaries (`16KB` ELF failures) | **100% Pure Dart/Flutter** across all 6 platforms (`Android`, `iOS`, `Web`, `macOS`, `Windows`, `Linux`) |
| **Monetary Precision** | IEEE-754 `double` rounding drift (`0.1 + 0.2 != 0.3`) and one hard-coded rounding rule | **Exact `BigInt`-backed `FormioDecimal`** + the official **ISO 4217 minor-unit table** (`JPY` 0, `SAR`/`AED`/`USD`/`EUR` 2, `KWD`/`BHD`/`OMR`/`JOD`/`TND` 3) + a **selectable rounding policy**: commercial (`awayFromZero`), banker's (`halfEven`), or truncation (`downwardTruncation`) per field, per form, or per expression |
| **Design Customization** | Locked into hardcoded Material widgets | **Universal `FormioThemeData` presentation modes** (`anchored`/`bottomSheet` selects, `table`/`cards` grids, `matrix`/`cards` surveys, `dropzone`/`button` files, full `fontFamily` & Dark Mode) + **`FormioComponentRegistry`** |
| **Remote & Cascading Selects** | Eagerly fetches every endpoint at startup | **On-demand `lazyLoad: true`**, cascading `filter` (`{{ data.* }}` / `{{ row.* }}`) + `refreshOn` + `clearOnRefresh`, DataGrid column sharing, and zero-waste `readOnly` hydration |
| **Dependency Footprint** | Forces `dio`, `http`, `file_picker`, `image_picker`, or old `intl ^0.18` | **Zero I/O Bloat & Universal Backend Fit** via `FormioNetworkAdapter`, `FormioFileAdapter`, `FormioDecimalSerialization`, `setFieldErrors` (`422`), `persistent`, async `onSubmit` lock, and `toFormioSubmission()` |
| **Read-Only Submissions** | Blank spinner until remote schema finishes loading | **Zero-Latency `FormioSubmissionViewer`** renders raw JSON immediately and upgrades seamlessly when schema arrives |
| **Bilingual RTL/LTR & Digits** | Partial English-only strings | **Built-in `ar` (RTL) & `en` (LTR)** + automatic Western numerals (`0123456789`) + UTC-to-timezone display boundaries |

---

## Installation

Add `formio_kit` to your `pubspec.yaml`:

```yaml
dependencies:
  formio_kit: ^1.3.1
```

Register `FormioLocalizationsDelegate.delegate` in your `MaterialApp` to unlock automatic `en` / `ar` (and custom locale) translations:

```dart
MaterialApp(
  localizationsDelegates: const [
    FormioLocalizationsDelegate.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const [Locale('en'), Locale('ar')],
  home: const MyFormScreen(),
);
```

---

## Quick Start

### 1. Declarative Form Rendering

```dart
import 'package:formio_kit/formio_kit.dart';
import 'package:material_ui/material_ui.dart';

class MyFormScreen extends StatelessWidget {
  const MyFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final schema = FormioSchema.fromJsonString('''
    {
      "title": "Invoice Approval",
      "display": "form",
      "components": [
        {
          "type": "textfield",
          "key": "vendorName",
          "label": "Vendor Name",
          "validate": { "required": true, "minLength": 3 }
        },
        {
          "type": "currency",
          "key": "amount",
          "label": "Amount (SAR)",
          "currency": "SAR",
          "defaultValue": "1000.00"
        },
        {
          "type": "currency",
          "key": "vat",
          "label": "VAT (15%)",
          "currency": "SAR",
          "disabled": true,
          "calculateValue": "value = data.amount * 0.15;"
        },
        {
          "type": "button",
          "key": "submit",
          "action": "submit",
          "label": "Approve & Submit"
        }
      ]
    }
    ''');

    return Scaffold(
      appBar: AppBar(title: Text(schema.title)),
      body: FormioForm(
        schema: schema,
        timezone: FormioTimezone.asiaRiyadh,
        onDraftChanged: (draft) {
          // Debounced auto-save hook for local storage.
        },
        onSubmit: (submissionData) {
          debugPrint('Validated payload: $submissionData');
        },
      ),
    );
  }
}
```

### 2. Programmatic Control (`FormioController`) & Virtualized Slivers

For 100+ field enterprise forms inside a `CustomScrollView`, use `FormioForm.sliver` with a dedicated `FormioController`:

```dart
final controller = FormioController(
  schema: schema,
  initialData: {'vendorName': 'Acme Arabia'},
  timezone: FormioTimezone.asiaRiyadh,
);

// Programmatic mutation, validation, and auto-scroll to first invalid field:
controller.patchData({'amount': '2500.00'});
final result = controller.validateAll();
if (result.isValid) {
  final payload = controller.toSubmissionMap();
}

// Always dispose controllers you create:
controller.dispose();
```

```dart
CustomScrollView(
  slivers: [
    const SliverAppBar(title: Text('Enterprise Form'), pinned: true),
    FormioForm.sliver(
      controller: controller,
      onSubmit: (data) => submitToApi(data),
    ),
  ],
);
```

### 3. Custom Design-System Overrides (`FormioComponentRegistry`)

Replace any component `type` globally (e.g., `'select'`, `'datetime'`) or target a specific field `key` (e.g., `'satisfactionRating'`) without losing validation, conditional visibility, or `O(1)` state binding:

```dart
final registry = FormioComponentRegistry.defaults
    .withKeyBuilder('satisfactionRating', (ctx) {
      final current = int.tryParse(ctx.fieldState.value?.toString() ?? '') ?? 0;
      return FormioFieldChrome(
        component: ctx.component,
        errorText: ctx.fieldState.errorText,
        child: Row(
          children: List.generate(5, (index) {
            final star = index + 1;
            return IconButton(
              onPressed: ctx.isReadOnly ? null : () => ctx.onChanged(star),
              icon: Icon(star <= current ? Icons.star : Icons.star_border),
            );
          }),
        ),
      );
    });

FormioForm(
  schema: schema,
  registry: registry,
  onSubmit: handleSave,
);
```

### 4. Zero-Latency Read-Only Submission Viewer (`FormioSubmissionViewer`)

Render historical submission payloads instantly—even while the form schema is still being fetched from your API:

```dart
FormioSubmissionViewer(
  data: submissionMap,
  schema: asyncSchemaOrNull, // Renders immediately when null; upgrades once non-null!
  timezone: FormioTimezone.asiaRiyadh,
  showCurrencyInWords: true, // Optional AR/EN Tafqeet beneath currency amounts
  optionOverrides: {'department': cachedDepartmentOptions},
  fieldFilter: (field) => field.key != 'duplicateHeaderKey',
  headerBuilder: (context) => const MyFinancialSummaryBanner(),
  footerBuilder: (context) => const MyVerificationSection(),
);
```

### 5. Clean Network & File Adapters (Zero Dependency Lock-in)

Plug in `Dio`, `http`, `file_picker`, or any custom enterprise client by implementing `FormioNetworkAdapter` and `FormioFileAdapter`:

```dart
class AppFormioNetworkAdapter implements FormioNetworkAdapter {
  AppFormioNetworkAdapter(this._dio);
  final Dio _dio;

  @override
  Future<Object?> fetchJson({
    required String url,
    required FormioComponentSchema component,
    Map<String, String> headers = const {},
  }) async {
    final response = await _dio.get<Object?>(
      url,
      options: Options(headers: headers),
    );
    return response.data;
  }
}
```

### 6. Exact Financial Math (`FormioDecimal`), ISO 4217 Currencies & Rounding Policy

```dart
final net = FormioDecimal.parse('1250.50');
final vat = net * FormioDecimal.parse('0.15'); // Exact 187.575
FormioCurrencyPreset.sar.format(vat); // "187.58 SAR" (default: commercial rounding)

final wallet = FormioDecimal.parse('99.999');
FormioCurrencyPreset.fromCode(
  'SAR',
  overrideRoundingMode: FormioRoundingMode.downwardTruncation,
).format(wallet); // "99.99 SAR" (spendable wallet: truncation)

// Any ISO 4217 code resolves its official minor units automatically.
FormioCurrencyPreset.fromCode('JPY').decimalDigits; // 0
FormioCurrencyPreset.fromCode('KWD').decimalDigits; // 3
FormioCurrencyPreset.fromCode('AED', overrideRoundingMode: FormioRoundingMode.halfEven);

// Bilingual Arabic & English monetary spelling (Tafqeet) that follows the same policy:
FormioTafqeet.format('18868.00', currencyCode: 'SAR', locale: 'ar');
FormioTafqeet.format('562.725', currencyCode: 'SAR', locale: 'en', roundingMode: FormioRoundingMode.halfEven);
```

**Fractional digits follow ISO 4217** (`FormioCurrencyPreset.isoMinorUnits`): `JPY`, `KRW`, `VND` use `0`; `SAR`, `AED`, `QAR`, `EGP`, `USD`, `EUR`, `GBP` and most currencies use `2`; `KWD`, `BHD`, `OMR`, `JOD`, `TND`, `IQD`, `LYD` use `3`; `CLF` uses `4`. Override per field with `decimalLimit` (`0..8`).

> **Defaults:** Saudi Riyal (`FormioCurrencyPreset.sar`: 2 decimals, ZATCA-style commercial rounding) is the default currency whenever a `currency` field omits `"currency"`, and every ISO 4217 preset rounds commercially (`awayFromZero`). Truncation or banker's rounding is never applied implicitly: opt in per field (`"roundingMode"`), per form (`defaultRoundingMode`), or via `overrideRoundingMode`. Any currency, digit count, and rounding mode can be chosen freely, including a **form-wide default currency** (`defaultCurrencyCode`, below) and an app-wide fallback (`FormioCurrencyPreset.fallbackCode`).

#### Pick one currency for the whole form

Set `defaultCurrencyCode` once instead of repeating `"currency"` on every field. Fields that declare their own `"currency"` keep it (multi-currency forms stay possible):

```dart
FormioForm(schema: schema, defaultCurrencyCode: 'USD');        // or 'SAR', 'AED', 'KWD', 'EUR', 'JPY'...
FormioSubmissionViewer(schema: schema, data: data, defaultCurrencyCode: 'USD');
controller.defaultCurrencyCode = 'AED'; // recalculates totals, payload, and amount-in-words instantly
```

**Currency precedence:** the field's `"currency"` → the form's `defaultCurrencyCode` → the application-wide `FormioCurrencyPreset.fallbackCode` (`SAR` unless you change it). Codes are case-insensitive, and digits/symbols follow ISO 4217 (`'kwd'` → `1,234.500 KWD`, `'usd'` → `$1,234.50`).

**Choose the last-resort currency for your whole app** (the value used when nothing else names a currency), once, before building any form:

```dart
void main() {
  FormioCurrencyPreset.fallbackCode = 'USD'; // 'AED', 'EUR', 'KWD'... ; null restores SAR
  runApp(const MyApp());
}
```

**Expressions follow the same defaults.** `data.amount.toFixed(2)` uses the form's `defaultRoundingMode` and `tafqeet(data.amount, '', 'en')` spells the amount in the form's default currency, while explicit arguments always win: `toFixed(2, 'halfEven')` and `tafqeet(amount, 'USD', 'en', 'bankers')`.

#### Choose the rounding policy that fits your legal and commercial context

| `roundingMode` (schema / Dart) | Aliases accepted in JSON | `562.725` → 2 dp | `-562.725` | `1.239` | Typical use |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **`awayFromZero`** *(default)* | `halfUp`, `commercial` | `562.73` | `-562.73` | `1.24` | Tax invoices, VAT, payroll, retail and consumer documents |
| **`halfEven`** | `bankers`, `half_even` | `562.72` | `-562.72` | `1.24` | General ledgers, interest and FX engines (statistically unbiased) |
| **`downwardTruncation`** | `truncate`, `towardZero` | `562.72` | `-562.72` | `1.23` | Spendable wallet balances and profit pay-outs (never credit value that does not exist) |

> `formio_kit` provides the mechanisms, not legal advice. ZATCA e-invoicing (`BR-DEC` rules) caps monetary totals at 2 decimals, and commercial rounding is the common convention for invoices; regulators and accounting standards differ by country, so confirm the rule that applies to your documents with your tax advisor.

**Precedence (highest first):**

1. `"roundingMode"` on the component (applies to `currency` and to `number` with `decimalLimit`):
   ```json
   { "type": "currency", "key": "walletBalance", "currency": "SAR",
     "roundingMode": "downwardTruncation", "calculateValue": "value = data.pendingProfit;" }
   ```
2. The form-level default — `FormioForm(defaultRoundingMode: ...)`, `FormioController.defaultRoundingMode`, and `FormioSubmissionViewer(defaultRoundingMode: ...)`. Assigning a new value to the controller recalculates every calculated field instantly (totals, payload, and amount-in-words stay consistent):
   ```dart
   controller.defaultRoundingMode = FormioRoundingMode.halfEven;
   ```
3. The currency preset default (`awayFromZero` for every built-in currency, whichever currency code resolved above).

Inside expressions, pick a mode per call: `data.amount.toFixed(2, 'halfEven')`, JSONLogic `{"round": [value, 2, "halfEven"]}`, and `tafqeet(amount, 'SAR', 'en', 'bankers')`. Calls that omit the mode (`toFixed(2)`, `tafqeet(amount, '', 'en')`) use the form-level `defaultRoundingMode`.

### 7. Multi-Line JavaScript, `moment(...)` & Custom Functions (Pure Dart)

Existing Form.io schemas keep working without a WebView or native JavaScript engine. Scripts run in a bounded, AST-cached pure-Dart interpreter (safe on Android 15/16 16 KB pages, iOS, and WebAssembly):

```json
{
  "type": "number",
  "key": "leaveDays",
  "label": "Leave Days",
  "disabled": true,
  "calculateValue": "var start = moment(data.startDate);\nvar end = moment(data.endDate);\nif (!start.isValid() || !end.isValid() || end.isBefore(start)) {\n  value = 0;\n} else {\n  value = end.diff(start, 'days') + 1 - workingDayGap(data.startDate, data.endDate);\n}"
}
```

Register host helpers once and call them from any `calculateValue`, `customConditional`, or `validate.custom` script:

```dart
FormioForm(
  schema: schema,
  customFunctions: {
    'workingDayGap': (args) => myHolidayCalendar.countHolidays(args[0], args[1]),
  },
  onSubmit: handleSave,
);
```

Array reducers, loops, `Math.*`, `RegExp`, and `tafqeet(...)` are supported too, with exact decimal results:

```js
value = (data.items || []).reduce((sum, row) => sum + row.qty * row.price, 0);
```

### 8. Form.io v5 Conditional Rules

Both the simple form and the Form.io v5 multi-condition form are evaluated identically by `FormioForm` and `FormioSubmissionViewer`:

```json
{
  "type": "textarea",
  "key": "justification",
  "label": "Justification",
  "conditional": {
    "show": true,
    "conjunction": "all",
    "conditions": [
      { "component": "amount", "operator": "greaterThanOrEqual", "value": 5000 },
      { "component": "channels", "operator": "isEqual", "value": "sms" }
    ]
  }
}
```

Supported operators: `isEqual`, `isNotEqual`, `isEmpty`, `isNotEmpty`, `includes`, `notIncludes`, `startsWith`, `endsWith`, `lessThan`, `lessThanOrEqual`, `greaterThan`, `greaterThanOrEqual`, and date comparisons (`isDateEqual`, `dateLessThan`, `dateGreaterThan`, ...). Multi-select arrays and `selectboxes` maps match by membership.

### 9. Universal Design-System Theming & Presentation Modes (`FormioThemeData`)

Adapt `formio_kit` to **any** brand or design system—Material 3, Cupertino, corporate dashboards, or custom enterprise themes—across Light and Dark modes without rewriting widgets:

```dart
final customTheme = FormioThemeData.fromMaterialTheme(Theme.of(context)).copyWith(
  // Custom typography propagated automatically to inputs, chips, viewer,
  // anchored OverlayPortal dropdowns, and modal bottom sheets:
  fontFamily: 'Inter',
  fontFamilyFallback: const ['Cairo'],

  // Component presentation strategies:
  selectPresentation: FormioSelectPresentation.anchored, // Choices.js inline menu or .bottomSheet
  radioLayout: FormioRadioLayout.auto,                   // .auto (honors schema inline), .inline, or .stacked
  dataGridPresentation: FormioDataGridPresentation.adaptive, // .adaptive, .table, or .cards
  surveyPresentation: FormioSurveyPresentation.adaptive,     // .adaptive, .matrix, or .cards
  filePresentation: FormioFilePresentation.dropzone,         // .dropzone or .button

  // Responsive & layout tokens:
  compactBreakpoint: 640.0,
  suppressSubmitButton: false, // Hide embedded submit button when host provides a sticky footer
  inputBorderRadius: 10.0,
  panelBorderRadius: 14.0,

  // Optional gradient panel headers & primary action buttons:
  panelHeaderAccentBorder: const BorderDirectional(
    start: BorderSide(color: Color(0xFF0284C7), width: 4),
  ),
  primaryButtonGradient: const LinearGradient(
    colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
  ),
);

FormioTheme(
  data: customTheme,
  child: FormioForm(
    schema: schema,
    onSubmit: handleSave,
  ),
);
```

### 10. Cascading `lazyLoad` Remote Selects & Zero-Waste `readOnly` Mode

Large forms with dozens of remote `dataSrc: "url"` dropdowns stay instant:
* **`lazyLoad: true`** defers HTTP calls until the user actually opens the dropdown (while immediately showing an inline loading state that transitions seamlessly into searchable options)—unless the field already carries an initial value that needs label resolution.
* **`filter`, `refreshOn`, and `clearOnRefresh`** interpolate `{{ data.* }}` and `{{ row.* }}` tokens, suppress premature calls while parent fields are empty, and automatically invalidate/re-fetch dependent dropdowns when parent values change.
* **`DataGrid` / `EditGrid` remote select columns** share fetched options across rows in `O(1)` memory.
* **`FormioForm(..., readOnly: true)`** renders the full multi-column form layout in read-only mode, skips HTTP requests for empty remote selects, and renders clickable file download tiles via `FormioFileAdapter.openFile`.

```json
{
  "type": "select",
  "key": "team",
  "label": "Sub-Team",
  "dataSrc": "url",
  "lazyLoad": true,
  "refreshOn": "department",
  "clearOnRefresh": true,
  "filter": "dept={{ data.department }}",
  "data": { "url": "https://api.example.com/teams" },
  "valueProperty": "id",
  "template": "{{ item.name }}"
}
```

### 11. Form.io Dynamic `logic` Rules, Calendar Textfields & Duplicate-Key Safety

`formio_kit` handles real-world schemas exported directly from Form.io Designer without manual JSON cleanup:
* **Dynamic `logic` rules**: evaluates `javascript`, `simple`, and `json` triggers with `property` actions (`hidden`, `disabled`, `validate.required`) and `value` actions, alongside `customDefaultValue` (such as `value = new Date()`).
* **Flatpickr calendar textfields & HTML icon affixes**: `textfield` components configured with `"widget": { "type": "calendar" }` automatically open date/time pickers while preserving date-only (`yyyy-MM-dd`) values, and embedded FontAwesome/Bootstrap HTML tags in `prefix`/`suffix` (such as `<i class="fa fa-calendar"></i>`) are cleanly converted into native Material icons.
* **Per-node isolation for duplicate `component.key`s**: schemas that bind multiple visible inputs, conditional branches, or layout panels (`panel`, `columns`, `table`) to the same `key` render with zero `GlobalKey` or `FocusNode` collisions while keeping shared submission values synchronized in `O(1)` (`controller.nodeListenable(component)`).

### 12. Universal Backend & REST API Integration (`FastAPI`, `ASP.NET`, `Laravel 422`, `Go`, `Firestore`, `Form.io Server`)

`formio_kit` adapts cleanly to every backend contract without forcing an HTTP client:

* **Decimal JSON serialization (`FormioDecimalSerialization`)**:
  * `exactString` *(default)*: emits 53-bit safe integers as `int` and fractional/currency values as exact base-10 strings (`"1250.50"`) with zero float drift.
  * `numbersOnly`: FinTech-safe hybrid emitting `number` fields as JSON `num` (`int` / `double`) while keeping `currency` fields as exact base-10 strings.
  * `jsonNumber`: emits both `number` and `currency` fields (including cells inside `datagrid` / `editgrid` rows) as JSON `num` for strict numeric schemas (`Pydantic float`, `Go float64`, `System.Text.Json`, `Firestore` numeric queries), keeping integers above `2^53 - 1` as exact strings on Web/WASM.
* **Async `onSubmit` double-submit lock & `HTTP 422 / 400` server error injection**:
  * Returning a `Future` from `onSubmit` (or calling `controller.submit(...)`) automatically sets `controller.isSubmitting` (`isSubmittingListenable`), renders an inline loading spinner on the submit button (standard and Wizard), blocks duplicate taps, and always unlocks inside `try / finally`.
  * `controller.setFieldErrors(errors)` maps backend field errors (`'workEmail'`, `'data.workEmail'`, or `'lineItems[0].unitPrice'`) directly under the matching inputs and smoothly scrolls (and switches Wizard steps) to the first invalid field.
* **Form.io `persistent` (`false` / `'client-only'`), `PATCH` `includeNulls`, and official Form.io Server envelope**:
  * Fields marked `"persistent": false` or `"persistent": "client-only"` (such as `confirmPassword`) remain available to live `JSONLogic` and `validate.custom` rules while automatically omitted from outbound `toSubmissionMap()` payloads.
  * Pass `includeNulls: true` for `PATCH` / `PUT` null-clearing, `excludeKeys` (including `'gridKey.columnKey'`), or `valueTransformer`, or call `controller.toFormioSubmission(state: 'submitted', metadata: ...)` for `{ "data": {...}, "state": "submitted", "metadata": {...} }` endpoints.

```dart
FormioForm(
  controller: controller,
  // Async Future automatically locks the submit button & shows a spinner:
  onSubmit: (data) async {
    try {
      final payload = controller.toSubmissionMap(
        decimalSerialization: FormioDecimalSerialization.numbersOnly,
        includeNulls: false,
        excludeKeys: const {'internalDraftTag'},
      );
      await api.post('/v1/purchase-orders', data: payload);
    } on ApiValidationException catch (e) {
      // Highlights offending fields & scrolls/jumps Wizard to the first error:
      controller.setFieldErrors(e.fieldErrors); // e.g. {'data.workEmail': 'Already registered'}
    }
  },
);

// Or build the official Form.io REST Server submission envelope:
final envelope = controller.toFormioSubmission(
  state: 'submitted',
  metadata: {'timezone': 'Asia/Riyadh', 'client': 'flutter'},
);
```

### 13. Row-Level `DataGrid` / `EditGrid` Rules (Calculations, Conditionals & Validation)

Every row of a repeating grid is evaluated with `row` (the current row) and `data` (the whole form) in scope, using the same exact `FormioDecimal` arithmetic and rounding policy as root fields:

```json
{
  "type": "datagrid", "key": "items", "label": "Invoice Lines",
  "components": [
    { "type": "number",   "key": "qty",       "defaultValue": 1 },
    { "type": "currency", "key": "unitPrice", "currency": "SAR" },
    { "type": "checkbox", "key": "hasDiscount" },
    { "type": "currency", "key": "discount",  "currency": "SAR", "clearOnHide": true,
      "conditional": { "show": true, "when": "hasDiscount", "eq": "true" },
      "validate": { "required": true,
        "custom": "valid = input <= (row.qty * row.unitPrice) ? true : 'Discount exceeds the line subtotal';" } },
    { "type": "currency", "key": "lineTotal", "currency": "SAR", "disabled": true,
      "calculateValue": "value = (row.qty * row.unitPrice) - (row.discount || 0);" }
  ]
},
{ "type": "currency", "key": "grandTotal", "currency": "SAR", "disabled": true,
  "calculateValue": "value = (data.items || []).reduce((sum, r) => sum + (r.lineTotal || 0), 0);" }
```

* A hidden cell with `clearOnHide: true` is excluded from row formulas, root totals, validation, `toSubmissionMap()`, and the read-only `FormioSubmissionViewer`.
* `table` presentation keeps columns aligned (a hidden cell shows `—` and a column hidden in every row is removed); `cards` presentation simply omits the hidden field.
* New rows (`Add another`) start from component defaults and compute their calculated columns immediately (`controller.createDefaultGridRow(grid)`).
* Custom builders can read per-cell state in one `O(rows × columns)` pass with `controller.resolveGridRowStates(grid, rows)`.

### 14. Accessibility (`ARIA` / `VoiceOver` / `TalkBack`) & AI Browser Agents (`FormioSemanticsScope`)

Every built-in `formio_kit` input exposes rich native semantics across **iOS VoiceOver / XCUITest**, **Android TalkBack / UIAutomator**, and **Flutter Web / WebAssembly (`Skwasm` & `CanvasKit`) DOM `ARIA` trees**:

* Deterministic field identifiers (`formio_field_<key>`), explicit input labels, `aria-required` (`isRequired`), `aria-invalid` (`SemanticsValidationResult.invalid`), and `aria-live` (`liveRegion`) error announcements.
* `aria-expanded` (`expanded`) on `Choices.js`-style `select` triggers, `selected` states on dropdown options and `Wizard` step chips, and distinct labeled clear (`×`) / remove actions.

On Flutter Web (`--wasm`), Flutter defers mounting `<flt-semantics>` DOM nodes behind `<flt-semantics-placeholder>` until activated. For assistive portals, **AI browser agents**, or Playwright/Selenium E2E suites that need the full `ARIA` tree from **frame zero** with automatic zero-leak `SemanticsHandle` disposal on unmount:

```dart
// 1. Per-form or per-viewer eager semantics (zero overhead when false):
FormioForm(
  schema: schema,
  eagerSemantics: FormioSemanticsScope.isRequestedByUri(), // true on ?a11y=1 or ?semantics=true
);

// 2. Or wrap an entire subtree / MaterialApp home with live toggle support:
FormioSemanticsScope(
  enabled: eagerA11yEnabled,
  child: MyEnterprisePortal(),
);
```

---

## Supported Form.io Components & Features

* **Text, Calendar & Masked Inputs**: `textfield` (including `"widget": { "type": "calendar" }` and HTML icon `prefix`/`suffix` extraction), `textarea`, `email`, `url`, `password` (with visibility toggle), `phoneNumber`, `tags`, `hidden`.
* **Exact Numeric & Financial**: `number`, `currency` (every ISO 4217 code with its official minor units, a selectable `roundingMode` — `awayFromZero` / `halfEven` / `downwardTruncation` — per field, per form, or per expression, via `FormioDecimal`), plus deterministic `ar`/`en` monetary spelling that follows the same policy (`FormioTafqeet` / `tafqeet(...)`).
* **Selection & Cascading Async Remote Data**: `select` (single, `multiple`, `Choices.js`-style anchored `OverlayPortal` dropdown or modal bottom sheet, `lazyLoad: true`, `filter`, `refreshOn`, `clearOnRefresh`, `values`, `json`, and `url` via `FormioNetworkAdapter` with sub-millisecond `{{ item.prop }}` compilation), `radio` (`inline` & `stacked`), `selectboxes`, `checkbox`, `switch` (Adaptive Material 3 / Cupertino).
* **Dates & Timezones**: `datetime`, `day`, `time` (stored in ISO-8601 UTC or pure `yyyy-MM-dd`; displayed in `Asia/Riyadh`, `Africa/Tripoli`, `UTC`, or device local timezone using Western numerals `0123456789` while preserving naive wall-clock timestamps).
* **Rich Media & Signatures**: `signature` (zero-dependency vector SVG pad with `RepaintBoundary` isolation), `file` (`dropzone` & `button` presentations, legacy URL/map normalization, clickable read-only download tiles via `FormioFileAdapter`).
* **Repeating & Matrix Data**: `datagrid` (`adaptive`, `table`, `cards`, including column-shared remote selects), `editgrid` — both with **row-level `calculateValue`, `conditional`, `logic`, `clearOnHide`, and row-scoped validation** — and `survey` (`adaptive`, `matrix`, `cards`).
* **Structural & Multi-Step Layouts**: Multi-page `wizard` (`FormioWizardStepper`), `panel`, `fieldset`, `well`, responsive 12-unit `columns`, `tabs`, `table`, `container`, `htmlelement`, `content`, `button` (`submit`, `reset`, `event` with optional `primaryButtonGradient`), and `FormioSkeleton`.
* **Logic, Multi-Line JS, `moment(...)` & Validation**: Pure-Dart `JsonLogicEvaluator` (including `reduce` and `_round`), Form.io dynamic `logic` triggers & property/value actions, `customDefaultValue`, AST-cached bounded `FormioExpressionEvaluator` (`if`/`else`, `for`/`while`, closures, `Array.reduce`/`map`/`filter`, `moment(...).diff/add/format`, `new Date(...)` comparisons & arithmetic, `Math.*`, `RegExp`, `tafqeet(...)`, and host-registered `customFunctions`), simple `when`/`eq` and Form.io v5 `conjunction` + `conditions[]` visibility rules, per-node duplicate-key isolation, `clearOnHide`, `persistent` (`true` / `false` / `'client-only'`), `setFieldErrors` (`HTTP 422 / 400`), `FormioDecimalSerialization`, async `onSubmit` double-submit lock, `toFormioSubmission()`, and runtime `FormioSchema.localize(dictionary)`.

---

## Running the Interactive Studio Example

Try the live **Flutter WebAssembly (`--wasm`)** studio directly in your browser without installing anything:

* **Live Interactive Demo (Default Lazy Canvas)**: [najiezzeldien.github.io/formio_kit](https://najiezzeldien.github.io/formio_kit/)
* **Live Interactive Demo (Eager `ARIA` / `Semantics` Tree for Screen Readers & AI Agents)**: [najiezzeldien.github.io/formio_kit/?a11y=1](https://najiezzeldien.github.io/formio_kit/?a11y=1)

Or run the bilingual (`AR` RTL / `EN` LTR, booting in English `LTR` by default) studio locally from [`example/`](https://github.com/najiezzeldien/formio_kit/tree/main/example) — covering the enterprise form, multi-step wizard, custom component registry, and read-only viewer with a live JSON playground:

```sh
cd example
flutter run
```

See [`example/README.md`](https://github.com/najiezzeldien/formio_kit/blob/main/example/README.md) for a tour of each tab.

---

## Sponsors

<p align="center">
  <a href="https://github.com/sponsors/najiezzeldien">
    <img src="https://raw.githubusercontent.com/najiezzeldien/sponsors/main/sponsors.svg" alt="Sponsor Naji Ezzeldien on GitHub Sponsors" />
  </a>
</p>

## Enterprise Support, Custom Integrations & Consulting

Need custom Form.io enterprise components, ERP / HR / ZATCA e-invoicing workflows, sponsored feature development, or Flutter architecture consulting?

* **GitHub Sponsors**: [github.com/sponsors/najiezzeldien](https://github.com/sponsors/najiezzeldien)
* **Official Portfolio & Direct Contact**: [najiezzeldien.github.io/naji_portfolio](https://najiezzeldien.github.io/naji_portfolio/)

---

## Contributing

Community contributions are welcome! Please read [CONTRIBUTING.md](https://github.com/najiezzeldien/formio_kit/blob/main/CONTRIBUTING.md) and [CODE_OF_CONDUCT.md](https://github.com/najiezzeldien/formio_kit/blob/main/CODE_OF_CONDUCT.md) before submitting a Pull Request to [`github.com/najiezzeldien/formio_kit`](https://github.com/najiezzeldien/formio_kit).

## License & Attribution

Copyright 2026 **Naji Ezzeldien** (`@najiezzeldien`).

Licensed under the **Apache License, Version 2.0** — free for commercial and open-source use while preserving author copyright and [`NOTICE`](https://github.com/najiezzeldien/formio_kit/blob/main/NOTICE) attribution. See [LICENSE](https://github.com/najiezzeldien/formio_kit/blob/main/LICENSE) for full terms.
