import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';
import '../preferences.dart';
import 'preference_labels.dart';
import 'setup_survey_screen.dart';

/// Settings tab. Changes are held here until Save, then applied everywhere
/// (`UC-PREF-customize-visual-preferences`). Placeholder: the unsaved-changes
/// prompt, the reset confirmation and the final layout are not built yet.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  VisitorPreferences? _draft;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final prefs = context.watch<Preferences>();
    final draft = _draft ?? prefs.current;
    final changed = _draft != null && _draft != prefs.current;

    void edit(VisitorPreferences next) => setState(() => _draft = next);

    Widget dropdown<T>(
      String label,
      T value,
      List<T> values,
      String Function(T) name,
      void Function(T) onChanged,
    ) {
      return ListTile(
        title: Text(label),
        trailing: DropdownButton<T>(
          value: value,
          onChanged: (v) => v == null ? null : onChanged(v),
          items: [
            for (final v in values)
              DropdownMenuItem(value: v, child: Text(name(v))),
          ],
        ),
      );
    }

    return PlaceholderPage(
      title: l10n.navSettings,
      useCases: const [
        'UC-PREF-customize-visual-preferences',
        'UC-TTS-voice-speed',
        'UC-PREF-toggle-captions',
        'UC-PREF-reset-preferences',
        'UC-PREF-retake-setup-survey',
      ],
      children: [
        dropdown(
          l10n.language,
          draft.language,
          AppLanguage.values,
          l10n.languageName,
          (v) => edit(draft.copyWith(language: v)),
        ),
        dropdown(
          l10n.textSize,
          draft.textSize,
          TextSize.values,
          l10n.textSizeName,
          (v) => edit(draft.copyWith(textSize: v)),
        ),
        dropdown(
          l10n.colorMode,
          draft.colorMode,
          ColorMode.values,
          l10n.colorModeName,
          (v) => edit(draft.copyWith(colorMode: v)),
        ),
        dropdown(
          l10n.voiceSpeed,
          draft.voiceSpeed,
          voiceSpeeds,
          (v) => '${v}x',
          (v) => edit(draft.copyWith(voiceSpeed: v)),
        ),
        SwitchListTile(
          title: Text(l10n.captions),
          value: draft.captionsOn,
          onChanged: (v) => edit(draft.copyWith(captionsOn: v)),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: changed
              ? () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await prefs.update(draft);
                  setState(() => _draft = null);
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.settingsSaved)),
                  );
                }
              : null,
          child: Text(l10n.save),
        ),
        const Divider(height: 32),
        ListTile(
          leading: const Icon(Icons.replay),
          title: Text(l10n.retakeSurvey),
          onTap: () {
            setState(() => _draft = null);
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(
                builder: (_) =>
                    const SetupSurveyScreen(mode: SurveyMode.retake),
              ),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.restart_alt),
          title: Text(l10n.resetPreferences),
          onTap: () async {
            final messenger = ScaffoldMessenger.of(context);
            await prefs.reset();
            setState(() => _draft = null);
            messenger.showSnackBar(SnackBar(content: Text(l10n.resetDone)));
          },
        ),
      ],
    );
  }
}
