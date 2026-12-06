import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../speech/speech_service.dart';
import '../preferences.dart';
import '../settings_draft.dart';
import 'preference_labels.dart';
import 'preference_preview.dart';
import 'setup_survey_screen.dart';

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

  /// `UC-PREF-retake-setup-survey`, after a confirmation. Unsaved changes are
  /// lost only if the visitor agrees (`UC-PREF-customize-visual-preferences`
  /// 3d).
  Future<void> _retakeSurvey(BuildContext context) async {
    final draft = context.read<SettingsDraft>();
    final l10n = AppLocalizations.of(context);
    final retake = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.retakeConfirmTitle),
        content: Text(
          draft.isDirty
              ? '${l10n.retakeConfirmMessage}\n\n${l10n.discardMessage}'
              : l10n.retakeConfirmMessage,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.retakeConfirm),
          ),
        ],
      ),
    );
    if (retake != true || !context.mounted) return;
    draft.discard();
    // Over the whole app, so the bottom bar is not on the survey.
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => const SetupSurveyScreen(mode: SurveyMode.retake),
      ),
    );
  }

  /// `UC-PREF-reset-preferences`. Unsaved changes are discarded only if the
  /// visitor agrees (`UC-PREF-customize-visual-preferences` 3d), and the
  /// reset is confirmed separately.
  Future<void> _reset(BuildContext context) async {
    final draft = context.read<SettingsDraft>();
    final preferences = context.read<Preferences>();
    final speech = context.read<SpeechService>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    if (draft.isDirty) {
      final discard = await _ask(
        context,
        title: l10n.discardTitle,
        message: l10n.discardMessage,
        no: l10n.keepEditing,
        yes: l10n.discard,
      );
      if (!discard || !context.mounted) return;
      draft.discard();
    }
    final confirmed = await _ask(
      context,
      title: l10n.resetConfirmTitle,
      message: l10n.resetConfirmMessage,
      no: l10n.cancel,
      yes: l10n.resetConfirm,
    );
    if (!confirmed) return;
    // A draft equal to the old values would otherwise hide the defaults.
    draft.discard();
    await speech.stop();
    if (await preferences.reset()) return;
    messenger.showSnackBar(SnackBar(content: Text(l10n.resetFailed)));
  }

  /// A two-button question. Dismissing it counts as [no].
  Future<bool> _ask(
    BuildContext context, {
    required String title,
    required String message,
    required String no,
    required String yes,
  }) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(no),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(yes),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  @override
  Widget build(BuildContext context) {
    // The retake and reset dialogs use the app's look, not the preview's.
    final screenContext = context;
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
                _Dropdown<AppLanguage>(
                  label: l10n.language,
                  selected: values.language,
                  options: AppLanguage.values,
                  name: l10n.languageName,
                  flag: l10n.languageFlag,
                  onChanged: (v) => draft.change(values.copyWith(language: v)),
                ),
                _Dropdown<TextSize>(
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
                // Disabled until built: they only show the values in effect.
                _MockVoiceSpeed(speed: values.voiceSpeed),
                _MockCaptions(on: values.captionsOn),
                ListTile(
                  title: Text(l10n.retakeSurvey),
                  onTap: () => _retakeSurvey(screenContext),
                ),
                ListTile(
                  title: Text(l10n.resetPreferences),
                  onTap: () => _reset(screenContext),
                ),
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
  });

  final String label;
  final T selected;
  final List<T> options;
  final String Function(T) name;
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
              RadioListTile<T>(value: option, title: Text(name(option))),
          ],
        ),
      ),
    );
  }
}

/// One preference as a titled dropdown.
class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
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
    final theme = Theme.of(context);
    // The menu opens outside the preview, so each item carries the previewed
    // text size with it.
    final media = MediaQuery.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: '$label, ${name(selected)}',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Text(label, style: theme.textTheme.titleMedium),
            ),
            DropdownButton<T>(
              value: selected,
              isExpanded: true,
              // Rows grow with the text instead of clipping it.
              itemHeight: null,
              dropdownColor: theme.colorScheme.surfaceContainer,
              style: theme.textTheme.bodyLarge,
              onChanged: (v) => v == null ? null : onChanged(v),
              items: [
                for (final option in options)
                  DropdownMenuItem<T>(
                    value: option,
                    child: MediaQuery(
                      data: media,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            if (flag != null) ...[
                              ExcludeSemantics(child: Text(flag!(option))),
                              const SizedBox(width: 12),
                            ],
                            Flexible(child: Text(name(option))),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A disabled stand-in for `UC-TTS-voice-speed`.
class _MockVoiceSpeed extends StatelessWidget {
  const _MockVoiceSpeed({required this.speed});

  final double speed;

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context).voiceSpeed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '$label: ${speed}x',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Slider(
          value: speed.clamp(0.75, 1.5),
          min: 0.75,
          max: 1.5,
          divisions: 3,
          label: '${speed}x',
          semanticFormatterCallback: (v) => '$label, ${v}x',
          onChanged: null,
        ),
      ],
    );
  }
}

/// A disabled stand-in for the captions toggle.
class _MockCaptions extends StatelessWidget {
  const _MockCaptions({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(AppLocalizations.of(context).captions),
      value: on,
      onChanged: null,
    );
  }
}
