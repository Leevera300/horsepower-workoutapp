import 'package:horsepower/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

String formatWon(AppLocalizations l, int won) => NumberFormat.currency(
  locale: l.localeName,
  symbol: '₩',
  decimalDigits: 0,
).format(won);
