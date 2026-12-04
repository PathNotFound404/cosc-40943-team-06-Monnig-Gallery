import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../preferences/preferences.dart';
import '../preferences/settings_draft.dart';

/// The voice speed control on Settings (`UC-TTS-voice-speed`): a radio list
/// of [voiceSpeeds]. A choice goes into the [SettingsDraft] only, and
/// Settings' Save stores it with the other preferences (`OI-35`).
class VoiceSpeedSelector extends StatelessWidget {
  const VoiceSpeedSelector({super.key});

  @override
  Widget build(BuildContext context) {
    // A clean draft shows the speed in effect, which can change without the
    // draft changing (`UC-PREF-reset-preferences`).
    context.watch<Preferences>();
    final draft = context.watch<SettingsDraft>();
    final values = draft.values;
    final label = AppLocalizations.of(context).voiceSpeed;
    // Settings previews the chosen language, so this follows it.
    final numbers = NumberFormat.decimalPattern(
      Localizations.localeOf(context).languageCode,
    );
    String name(double speed) => '${numbers.format(speed)}x';

    // The group's label carries the current speed (`USE-screen-reader`).
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: '$label, ${name(values.voiceSpeed)}',
      child: RadioGroup<double>(
        groupValue: values.voiceSpeed,
        onChanged: (v) =>
            v == null ? null : draft.change(values.copyWith(voiceSpeed: v)),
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
            for (final speed in voiceSpeeds)
              RadioListTile<double>(value: speed, title: Text(name(speed))),
          ],
        ),
      ),
    );
  }
}
