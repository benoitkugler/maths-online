import 'package:flutter/widgets.dart';

/// A decimal separator a math field can display.
///
/// These are the two decimal markers used by the app. The separator only
/// affects what a field displays and announces; the TeX a field reports always
/// uses the canonical `.`.
enum DecimalSeparator {
  /// The dot used by e.g. `en`, and the canonical separator in TeX values.
  dot('.'),

  /// The comma used by e.g. `fr`.
  comma(',');

  const DecimalSeparator(this.symbol);

  /// The character that is displayed.
  final String symbol;

  /// The separator of the current locale, or [dot] for unsupported locales.
  ///
  /// The [context] is used for a dependency on [Localizations]. See
  /// [fromLocale] for the app-specific mapping.
  static DecimalSeparator of(BuildContext context) =>
      fromLocale(Localizations.localeOf(context));

  /// The separator for the app's supported locales.
  ///
  /// French uses a comma, English uses a dot, and unsupported locales fall
  /// back to [dot]. Only the language code is needed; country codes do not
  /// affect this app-specific mapping.
  static DecimalSeparator fromLocale(Locale locale) =>
      locale.languageCode == 'fr' ? comma : dot;

  /// Rewrites the canonical `.` decimal separators in [tex] to this separator.
  ///
  /// The separator is wrapped in a TeX group (`{,}`) because a bare comma is
  /// spaced as if it separated a list, which would put a gap after it.
  String applyTo(String tex) =>
      this == dot ? tex : tex.replaceAll('.', '{$symbol}');
}
