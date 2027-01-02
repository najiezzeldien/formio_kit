import 'package:flutter/foundation.dart';

import 'formio_decimal.dart';
import 'formio_rounding_mode.dart';

/// Immutable currency formatting and rounding rules for monetary Form.io fields.
///
/// Fractional digits follow the official ISO 4217 minor-unit table (for example
/// `JPY` has `0`, `SAR` / `AED` / `USD` / `EUR` have `2`, and `KWD` / `BHD` /
/// `OMR` / `JOD` / `TND` / `IQD` have `3`). Saudi Riyal ([sar]) is the default
/// fallback currency, and every built-in preset rounds with
/// [FormioRoundingMode.awayFromZero] (commercial / tax-invoice rounding) unless
/// a different [roundingMode] is requested per field (`"roundingMode"` in the
/// schema), per form (`defaultRoundingMode`), or through [copyWith].
@immutable
class FormioCurrencyPreset {
  /// Creates a currency preset with explicit [code], [symbol], [decimalDigits],
  /// and [roundingMode].
  const FormioCurrencyPreset({
    required this.code,
    required this.symbol,
    required this.decimalDigits,
    this.roundingMode = FormioRoundingMode.awayFromZero,
    this.symbolAsSuffix = false,
  }) : assert(decimalDigits >= 0 && decimalDigits <= 8);

  /// Saudi Riyal (`SAR`): 2 decimals (halalas), commercial rounding as required
  /// by ZATCA e-invoicing (`BR-DEC` rules cap monetary totals at 2 decimals).
  static const FormioCurrencyPreset sar = FormioCurrencyPreset(
    code: 'SAR',
    symbol: 'SAR',
    decimalDigits: 2,
    roundingMode: FormioRoundingMode.awayFromZero,
    symbolAsSuffix: true,
  );

  /// Libyan Dinar (`LYD`): 3 decimals (ISO 4217), commercial rounding.
  static const FormioCurrencyPreset lyd = FormioCurrencyPreset(
    code: 'LYD',
    symbol: 'LYD',
    decimalDigits: 3,
    roundingMode: FormioRoundingMode.awayFromZero,
    symbolAsSuffix: true,
  );

  /// United States Dollar (`USD`): 2 decimals, commercial rounding.
  static const FormioCurrencyPreset usd = FormioCurrencyPreset(
    code: 'USD',
    symbol: r'$',
    decimalDigits: 2,
    roundingMode: FormioRoundingMode.awayFromZero,
  );

  /// Euro (`EUR`): 2 decimals, commercial rounding.
  static const FormioCurrencyPreset eur = FormioCurrencyPreset(
    code: 'EUR',
    symbol: '€',
    decimalDigits: 2,
    roundingMode: FormioRoundingMode.awayFromZero,
  );

  /// ISO 4217 minor units for every currency that does **not** use two
  /// fractional digits. Any code absent from this map uses `2`.
  static const Map<String, int> isoMinorUnits = <String, int>{
    // Zero-decimal currencies.
    'BIF': 0,
    'CLP': 0,
    'DJF': 0,
    'GNF': 0,
    'ISK': 0,
    'JPY': 0,
    'KMF': 0,
    'KRW': 0,
    'PYG': 0,
    'RWF': 0,
    'UGX': 0,
    'UYI': 0,
    'VND': 0,
    'VUV': 0,
    'XAF': 0,
    'XOF': 0,
    'XPF': 0,
    // Three-decimal currencies.
    'BHD': 3,
    'IQD': 3,
    'JOD': 3,
    'KWD': 3,
    'LYD': 3,
    'OMR': 3,
    'TND': 3,
    // Four-decimal units of account.
    'CLF': 4,
    'UYW': 4,
  };

  static const Map<String, String> _prefixSymbols = <String, String>{
    'USD': r'$',
    'EUR': '€',
    'GBP': '£',
    'JPY': '¥',
    'INR': '₹',
  };

  /// ISO 4217 3-letter currency code (such as `SAR`, `USD`, `AED`, or `KWD`).
  final String code;

  /// Display symbol or short label rendered next to the amount.
  final String symbol;

  /// Number of fractional digits preserved for minor units.
  final int decimalDigits;

  /// Rounding discipline applied when quantizing values to [decimalDigits].
  final FormioRoundingMode roundingMode;

  /// Whether [symbol] appears after the numeric value instead of before it.
  final bool symbolAsSuffix;

  static String _fallbackCode = 'SAR';

  /// Application-wide ISO 4217 currency used when neither a field (`"currency"`)
  /// nor a form (`defaultCurrencyCode`) names one. Defaults to `SAR`.
  ///
  /// Configure it once at startup (the same way as `Intl.defaultLocale`), for
  /// example `FormioCurrencyPreset.fallbackCode = 'USD';` in `main()`. Assigning
  /// `null` or a blank value restores `SAR`. Forms and controllers that already
  /// exist keep the values they computed, so set it before building any form.
  static String get fallbackCode => _fallbackCode;

  static set fallbackCode(String? currencyCode) {
    _fallbackCode = normalizeCode(currencyCode) ?? 'SAR';
  }

  /// Normalizes an ISO 4217 [currencyCode] (trimmed and upper-cased). Returns
  /// `null` when it is missing or blank so callers can fall back to the next
  /// level of the currency precedence chain.
  static String? normalizeCode(String? currencyCode) {
    final normalized = currencyCode?.trim().toUpperCase();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }

  /// Returns the ISO 4217 minor-unit count for [currencyCode] (`2` when the
  /// code is unknown or empty).
  static int minorUnitsOf(String? currencyCode) {
    final normalized = (currencyCode ?? '').trim().toUpperCase();
    return isoMinorUnits[normalized] ?? 2;
  }

  /// Resolves a preset from an ISO 4217 [currencyCode].
  ///
  /// * Fractional digits come from the ISO 4217 table ([minorUnitsOf]) unless
  ///   [overrideDecimalDigits] is supplied (clamped to `0..8`).
  /// * Rounding is [FormioRoundingMode.awayFromZero] unless
  ///   [overrideRoundingMode] is supplied.
  /// * An empty or missing code falls back to [fallbackCode] (`SAR` unless the
  ///   application configured another currency).
  factory FormioCurrencyPreset.fromCode(
    String? currencyCode, {
    int? overrideDecimalDigits,
    FormioRoundingMode? overrideRoundingMode,
  }) {
    final resolvedCode = normalizeCode(currencyCode) ?? _fallbackCode;
    final base = switch (resolvedCode) {
      'SAR' => sar,
      'LYD' => lyd,
      'USD' => usd,
      'EUR' => eur,
      _ => FormioCurrencyPreset(
        code: resolvedCode,
        symbol: _prefixSymbols[resolvedCode] ?? resolvedCode,
        decimalDigits: minorUnitsOf(resolvedCode),
        symbolAsSuffix: !_prefixSymbols.containsKey(resolvedCode),
      ),
    };
    return base.copyWith(
      decimalDigits: overrideDecimalDigits?.clamp(0, 8),
      roundingMode: overrideRoundingMode,
    );
  }

  /// Returns a copy with the supplied values replaced (or `this` when nothing
  /// changes).
  FormioCurrencyPreset copyWith({
    String? symbol,
    int? decimalDigits,
    FormioRoundingMode? roundingMode,
    bool? symbolAsSuffix,
  }) {
    final nextSymbol = symbol ?? this.symbol;
    final nextDigits = decimalDigits ?? this.decimalDigits;
    final nextMode = roundingMode ?? this.roundingMode;
    final nextSuffix = symbolAsSuffix ?? this.symbolAsSuffix;
    if (nextSymbol == this.symbol &&
        nextDigits == this.decimalDigits &&
        nextMode == this.roundingMode &&
        nextSuffix == this.symbolAsSuffix) {
      return this;
    }
    return FormioCurrencyPreset(
      code: code,
      symbol: nextSymbol,
      decimalDigits: nextDigits,
      roundingMode: nextMode,
      symbolAsSuffix: nextSuffix,
    );
  }

  /// Quantizes [amount] to [decimalDigits] using this preset's [roundingMode].
  FormioDecimal quantize(FormioDecimal amount) =>
      amount.round(decimalDigits: decimalDigits, roundingMode: roundingMode);

  /// Formats [amount] using Western numerals (`0123456789`) and this preset's
  /// [decimalDigits], [roundingMode], and [symbol].
  String format(FormioDecimal amount, {bool includeSymbol = true}) {
    final formatted = amount.format(
      decimalDigits: decimalDigits,
      roundingMode: roundingMode,
      thousandSeparator: ',',
    );
    if (!includeSymbol || symbol.isEmpty) {
      return formatted;
    }
    return symbolAsSuffix ? '$formatted $symbol' : '$symbol$formatted';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FormioCurrencyPreset &&
          other.code == code &&
          other.symbol == symbol &&
          other.decimalDigits == decimalDigits &&
          other.roundingMode == roundingMode &&
          other.symbolAsSuffix == symbolAsSuffix);

  @override
  int get hashCode =>
      Object.hash(code, symbol, decimalDigits, roundingMode, symbolAsSuffix);

  @override
  String toString() =>
      'FormioCurrencyPreset($code, $decimalDigits dp, ${roundingMode.name})';
}
