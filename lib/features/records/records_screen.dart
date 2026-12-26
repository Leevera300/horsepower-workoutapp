import 'package:horsepower/app/theme.dart';
import 'package:horsepower/features/records/records_list.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class RecordsScreen extends StatelessWidget {
  const RecordsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(context).records)),
    body: const SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(12, AppSpacing.sm, 12, AppSpacing.xl),
        child: RecordsList(),
      ),
    ),
  );
}
