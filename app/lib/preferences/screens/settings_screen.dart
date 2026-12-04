import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../preferences.dart';
import '../settings_draft.dart';
import 'preference_labels.dart';
import 'preference_preview.dart';

/// The Settings tab (`UC-PREF-customize-visual-preferences`). Choices are
/// previewed here only, and reach the rest of the app on Save.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _save(BuildContext context) async {
    final draft = context.read<SettingsDraft>();
    if (!draft.isDirty) return;
    final messenger = ScaffoldMessenger.of(context);
    final next = draft.values;
    final saved = await context.read<Preferences>().update(next);
    draft.discard();
    // The message is in the language just chosen.
    final l10n = lookupAppLocalizations(Locale(next.language.code));
    messenger.showSnackBar(
      SnackBar(
        content: Text(saved ? l10n.settingsSaved : l10n.settingsSaveFailed),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<Preferences>();
    final draft = context.watch<SettingsDraft>();
    final values = draft.values;

    return PreferencePreview(
      preferences: values,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return Scaffold(
          appBar: AppBar(title: Text(l10n.navSettings)),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Choices<AppLanguage>(
                  label: l10n.language,
                  selected: values.language,
                  options: AppLanguage.values,
                  name: l10n.languageName,
                  flag: l10n.languageFlag,
                  onChanged: (v) => draft.change(values.copyWith(language: v)),
                ),
                _Choices<TextSize>(
                  label: l10n.textSize,
                  selected: values.textSize,
                  options: TextSize.values,
                  name: l10n.textSizeName,
                  onChanged: (v) => draft.change(values.copyWith(textSize: v)),
                ),
                _Choices<ColorMode>(
                  label: l10n.colorMode,
                  selected: values.colorMode,
                  options: ColorMode.values,
                  name: l10n.colorModeName,
                  onChanged: (v) => draft.change(values.copyWith(colorMode: v)),
                ),
                const Divider(),
                // Blank placeholders: their own use cases will build them.
                ListTile(title: Text(l10n.voiceSpeed)),
                ListTile(title: Text(l10n.captions)),
                ListTile(title: Text(l10n.retakeSurvey)),
                ListTile(title: Text(l10n.resetPreferences)),
              ],
            ),
          ),
          bottomNavigationBar: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: () => _save(context),
              child: Text(l10n.save),
            ),
          ),
        );
      },
    );
  }
}

/// One preference as a titled list of radio buttons.
class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.label,
    required this.selected,
    required this.options,
    required this.name,
    required this.onChanged,
    this.flag,
  });

  final String label;
  final T selected;
  final List<T> options;
  final String Function(T) name;
  final String Function(T)? flag;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    // The group's label carries the current value (`USE-screen-reader`).
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: '$label, ${name(selected)}',
      child: RadioGroup<T>(
        groupValue: selected,
        onChanged: (v) => v == null ? null : onChanged(v),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: ExcludeSemantics(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            for (final option in options)
              RadioListTile<T>(
                value: option,
                title: Text(name(option)),
                secondary: flag == null
                    ? null
                    : ExcludeSemantics(child: Text(flag!(option))),
              ),
          ],
        ),
      ),
    );
  }
}
