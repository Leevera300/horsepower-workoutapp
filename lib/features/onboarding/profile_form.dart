import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/app/preferences.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/profile.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/profile_labels.dart';
import 'package:horsepower/shared/units.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

/// Creates a profile, or edits [initial]. Scrolls by itself.
class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({required this.onSave, this.initial, super.key});

  final Profile? initial;
  final Future<void> Function(Profile) onSave;

  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

/// Accepts a decimal comma.
double? _decimal(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

int? _age(String s) {
  final v = int.tryParse(s.trim());
  return v != null && v >= 13 && v <= 100 ? v : null;
}

/// [value] in units of [unit], as it goes into a field.
String shownMeasure(double? value, double unit) => value == null
    ? ''
    : _number(unit == 1 ? value : (value / unit * 10).round() / 10);

/// The metric value typed in [c]. Left as it was, it is [initial] itself, not
/// what rounding made of it.
double? readMeasure(
  TextEditingController c,
  double unit,
  double? initial,
  int min,
  int max,
) {
  if (initial != null && c.text == shownMeasure(initial, unit)) return initial;
  final typed = _decimal(c.text);
  final v = typed == null ? null : typed * unit;
  return v != null && v >= min && v <= max ? v : null;
}

String measureRangeError(AppLocalizations l, int min, int max, double unit) =>
    l.profileRangeError((min / unit).ceil(), (max / unit).floor());

/// '92' rather than '92.0'.
String _number(double? v) =>
    v == null ? '' : v.toString().replaceFirst(RegExp(r'\.0$'), '');

class _ProfileFormState extends ConsumerState<ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _ageText = TextEditingController(
    text: widget.initial?.age.toString(),
  );
  late final Units _units = ref.read(unitsProvider);
  late final _height = TextEditingController(
    text: shownMeasure(widget.initial?.heightCm, _units.cm),
  );
  late final _weight = TextEditingController(
    text: shownMeasure(widget.initial?.weightKg, _units.kg),
  );
  late Gender? _gender = widget.initial?.gender;
  late TrainingGoal? _goal = widget.initial?.goal;
  late TrainingExperience? _experience = widget.initial?.trainingExperience;
  late final Set<Equipment> _equipment = {...?widget.initial?.equipment};
  var _submitted = false;
  var _saving = false;

  double? get _heightCm =>
      readMeasure(_height, _units.cm, widget.initial?.heightCm, 100, 250);
  double? get _weightKg =>
      readMeasure(_weight, _units.kg, widget.initial?.weightKg, 30, 300);

  @override
  void dispose() {
    for (final c in [_name, _ageText, _height, _weight]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    if (!_form.currentState!.validate()) {
      // The first error may be above the button, out of sight.
      WidgetsBinding.instance.addPostFrameCallback((_) => _showFirstError());
      return;
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).profileSaveError;
    final initial = widget.initial;
    try {
      await widget.onSave(
        Profile(
          id: initial?.id ?? const Uuid().v4(),
          name: _name.text.trim(),
          gender: _gender!,
          age: _age(_ageText.text)!,
          heightCm: _heightCm!,
          weightKg: _weightKg!,
          goal: _goal!,
          trainingExperience: _experience!,
          equipment: [
            for (final e in Equipment.values)
              if (_equipment.contains(e)) e,
          ],
          createdAt: initial?.createdAt ?? ref.read(clockProvider)().toUtc(),
        ),
      );
    } on Exception catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showFirstError() {
    if (!mounted) return;
    Element? first;
    void visit(Element e) {
      if (first != null) return;
      if (e case StatefulElement(state: final FormFieldState<Object?> field)
          when field.hasError) {
        first = e;
        return;
      }
      e.visitChildren(visit);
    }

    context.visitChildElements(visit);
    if (first != null) {
      Scrollable.ensureVisible(
        first!,
        alignment: 0.1,
        duration: const Duration(milliseconds: 300),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final age = _age(_ageText.text);
    final weight = _weightKg;
    final weightClass = weight == null
        ? '—'
        : weightClassName(l, WeightClass.fromKg(weight));
    final ageGroup = age == null ? '—' : ageGroupName(l, AgeGroup.fromAge(age));
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
      borderSide: const BorderSide(color: AppColors.outline),
    );
    return Theme(
      data: Theme.of(context).copyWith(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.panelRaised,
          border: border,
          enabledBorder: border,
          errorMaxLines: 3,
        ),
        chipTheme: Theme.of(context).chipTheme.copyWith(
          backgroundColor: AppColors.bg,
          selectedColor: AppColors.primaryDim,
          checkmarkColor: AppColors.primary,
          // The default is dark on a selected chip.
          labelStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: AppColors.text),
          side: WidgetStateBorderSide.resolveWith(
            (states) => BorderSide(
              color: states.contains(WidgetState.selected)
                  ? AppColors.primary
                  : AppColors.outline,
            ),
          ),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        // Not a lazy list: every field must exist to be validated.
        child: Form(
          key: _form,
          autovalidateMode: _submitted
              ? AutovalidateMode.always
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('profileName'),
                controller: _name,
                maxLength: 40,
                // Says why typing stops, once it is close.
                buildCounter:
                    (
                      _, {
                      required currentLength,
                      required isFocused,
                      required maxLength,
                    }) => currentLength < maxLength! - 5
                    ? null
                    : Text('$currentLength/$maxLength'),
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l.name),
                validator: (s) => s!.trim().isEmpty ? l.profileNameError : null,
              ),
              const SizedBox(height: AppSpacing.md),
              _choices<Gender>(
                title: l.gender,
                values: Gender.values,
                label: (g) => genderName(l, g),
                initial: _gender,
                onChanged: (v) => _gender = v,
              ),
              const SizedBox(height: AppSpacing.md),
              _numberField(
                'profileAge',
                _ageText,
                l.age,
                (s) =>
                    _age(s!) == null ? l.profileWholeRangeError(13, 100) : null,
              ),
              const SizedBox(height: AppSpacing.md),
              _numberField(
                'profileHeight',
                _height,
                l.profileHeightCm,
                (_) => _heightCm == null
                    ? measureRangeError(l, 100, 250, _units.cm)
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              _numberField(
                'profileWeight',
                _weight,
                l.profileWeightKg,
                (_) => _weightKg == null
                    ? measureRangeError(l, 30, 300, _units.kg)
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              _choices<TrainingGoal>(
                title: l.goal,
                values: TrainingGoal.values,
                label: (g) => goalName(l, g),
                initial: _goal,
                onChanged: (v) => _goal = v,
              ),
              const SizedBox(height: AppSpacing.md),
              _choices<TrainingExperience>(
                title: l.trainingExperience,
                values: TrainingExperience.values,
                label: (e) => experienceName(l, e),
                initial: _experience,
                onChanged: (v) => _experience = v,
              ),
              const SizedBox(height: AppSpacing.md),
              PanelCard(
                title: l.availableEquipment,
                titleSuffix: l.profileOptional,
                child: _wrap([
                  for (final e in Equipment.values)
                    FilterChip(
                      label: _chipLabel(equipmentName(l, e)),
                      selected: _equipment.contains(e),
                      onSelected: (on) => setState(
                        () => on ? _equipment.add(e) : _equipment.remove(e),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: AppSpacing.lg),
              // Rebuilt from the controllers, so it follows the typing.
              Text(
                '${l.weightClass}: $weightClass\n${l.ageGroup}: $ageGroup',
                key: const Key('profileDerived'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: AppColors.primary, height: 1.6),
              ),
              const SizedBox(height: AppSpacing.lg),
              NeonButton(
                label: l.saveProfile,
                onPressed: _saving ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numberField(
    String key,
    TextEditingController controller,
    String label,
    FormFieldValidator<String> validator,
  ) => TextFormField(
    key: Key(key),
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    textInputAction: TextInputAction.next,
    decoration: InputDecoration(labelText: label),
    onChanged: (_) => setState(() {}),
    validator: validator,
  );

  Widget _wrap(List<Widget> children) => SizedBox(
    width: double.infinity,
    child: Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: children,
    ),
  );

  // Chips fade overflowing labels, which clips Hangul while the web font loads.
  Widget _chipLabel(String text) => Text(text, overflow: TextOverflow.visible);

  /// A required pick-one group of chips.
  Widget _choices<T>({
    required String title,
    required List<T> values,
    required String Function(T) label,
    required T? initial,
    required ValueChanged<T> onChanged,
  }) => FormField<T>(
    initialValue: initial,
    validator: (v) =>
        v == null ? AppLocalizations.of(context).profilePickError : null,
    builder: (field) => PanelCard(
      title: title,
      accent: field.hasError ? AppColors.warning : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _wrap([
            for (final v in values)
              ChoiceChip(
                label: _chipLabel(label(v)),
                selected: field.value == v,
                onSelected: (_) {
                  onChanged(v);
                  field.didChange(v);
                },
              ),
          ]),
          if (field.hasError)
            Text(
              field.errorText!,
              style: const TextStyle(color: AppColors.warning),
            ),
        ],
      ),
    ),
  );
}
