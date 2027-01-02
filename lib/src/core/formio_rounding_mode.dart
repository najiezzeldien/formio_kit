/// Rounding strategies applied to [FormioDecimal] monetary and numeric values.
///
/// Every strategy is a recognised accounting practice; pick the one your legal
/// and commercial context requires:
///
/// * [awayFromZero] — commercial / tax-invoice rounding (`ZATCA`, `VAT`, retail
///   and consumer documents). This is the default for every built-in currency.
/// * [halfEven] — banker's rounding for general ledgers, interest and FX
///   engines, where rounding errors must cancel out statistically.
/// * [downwardTruncation] — discards excess digits toward zero; intended for
///   spendable wallet balances and profit pay-outs so the platform never
///   credits value that does not exist.
library;

/// Defines how fractional digits beyond a target scale are rounded.
enum FormioRoundingMode {
  /// Rounds ties away from zero (`0.005` becomes `0.01`, `-0.005` becomes
  /// `-0.01`). Standard commercial rounding and the rule expected by tax
  /// authorities such as ZATCA for invoice amounts.
  awayFromZero,

  /// Truncates extra fractional digits toward zero without rounding up
  /// (`3.3339` becomes `3.333`). Use for spendable wallet balances and
  /// profit pay-outs, not for tax invoices.
  downwardTruncation,

  /// Rounds ties to the nearest even digit (banker's rounding: `2.345` becomes
  /// `2.34`, `2.355` becomes `2.36`). Statistically unbiased, recommended for
  /// general-ledger and interest computations.
  halfEven;

  static final RegExp _separators = RegExp(r'[\s_\-]');

  /// Parses a schema or configuration [raw] value into a [FormioRoundingMode],
  /// returning `null` when it is empty or unrecognised.
  ///
  /// Matching ignores case, spaces, underscores, and hyphens, and accepts these
  /// aliases:
  ///
  /// * [awayFromZero]: `awayFromZero`, `halfUp`, `commercial`, `roundHalfUp`,
  ///   `arithmetic`.
  /// * [halfEven]: `halfEven`, `bankers`, `banker`, `bankersRounding`,
  ///   `roundHalfEven`.
  /// * [downwardTruncation]: `downwardTruncation`, `truncate`, `truncation`,
  ///   `towardZero`, `roundDown`, `down`.
  static FormioRoundingMode? tryParse(Object? raw) {
    if (raw is FormioRoundingMode) return raw;
    if (raw is! String) return null;
    final key = raw.trim().toLowerCase().replaceAll(_separators, '');
    return switch (key) {
      'awayfromzero' ||
      'halfup' ||
      'halfawayfromzero' ||
      'commercial' ||
      'roundhalfup' ||
      'arithmetic' => FormioRoundingMode.awayFromZero,
      'halfeven' ||
      'bankers' ||
      'banker' ||
      'bankersrounding' ||
      'roundhalfeven' => FormioRoundingMode.halfEven,
      'downwardtruncation' ||
      'truncate' ||
      'truncation' ||
      'truncated' ||
      'towardzero' ||
      'rounddown' ||
      'down' => FormioRoundingMode.downwardTruncation,
      _ => null,
    };
  }
}
