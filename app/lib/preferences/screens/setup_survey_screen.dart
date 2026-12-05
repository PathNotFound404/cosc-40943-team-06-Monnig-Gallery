import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../preferences.dart';
import 'preference_labels.dart';

enum SurveyMode {
  /// `UC-PREF-first-launch-survey`: shown instead of Home; has Skip.
  firstLaunch,

  /// `UC-PREF-retake-setup-survey`: opened from Settings; has Cancel.
  retake,
}

/// The two-screen setup survey: language, then text size and color mode.
///
/// Answers are previewed on the survey itself as soon as they are chosen,
/// but reach the rest of the app only on Finish (or Skip on first launch).
/// Placeholder: the flow works, the layout and extensions are not built yet.
class SetupSurveyScreen extends StatefulWidget {
  const SetupSurveyScreen({super.key, required this.mode});

  final SurveyMode mode;

  @override
  State<SetupSurveyScreen> createState() => _SetupSurveyScreenState();
}

class _SetupSurveyScreenState extends State<SetupSurveyScreen> {
  late VisitorPreferences _draft;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    final current = context.read<Preferences>().current;
    // First launch starts from defaults; a retake from the current values.
    _draft = widget.mode == SurveyMode.retake
        ? current
        : VisitorPreferences(
            setupSurveyCompleted: current.setupSurveyCompleted,
          );
  }

  Future<void> _finish(VisitorPreferences answers) async {
    final navigator = Navigator.of(context);
    await context.read<Preferences>().completeSetupSurvey(answers);
    if (widget.mode == SurveyMode.retake) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    // Live preview: this screen alone uses the draft's language, theme and
    // text size (`UC-PREF-first-launch-survey`, "Live preview").
    return Localizations.override(
      context: context,
      locale: Locale(_draft.language.code),
      child: Theme(
        data: _draft.colorMode == ColorMode.dark
            ? AppTheme.dark
            : AppTheme.light,
        child: Builder(
          builder: (context) =>
              applyTextSize(context, _draft.textSize, _buildSurvey(context)),
        ),
      ),
    );
  }

  Widget _buildSurvey(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isFirstLaunch = widget.mode == SurveyMode.firstLaunch;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          _step == 0 ? l10n.surveyLanguageTitle : l10n.surveyDisplayTitle,
        ),
        actions: [
          TextButton(
            onPressed: isFirstLaunch
                // Skip keeps answers already given, defaults for the rest (*a1).
                ? () => _finish(_draft)
                : () => Navigator.of(context).pop(),
            child: Text(isFirstLaunch ? l10n.skip : l10n.cancel),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: _step == 0
            ? _languageStep(l10n)
            : _displayStep(context, l10n),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              if (_step == 1)
                OutlinedButton(
                  onPressed: () => setState(() => _step = 0),
                  child: Text(l10n.back),
                ),
              const Spacer(),
              FilledButton(
                onPressed: _step == 0
                    ? () => setState(() => _step = 1)
                    : () => _finish(_draft),
                child: Text(_step == 0 ? l10n.next : l10n.finish),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _languageStep(AppLocalizations l10n) => [
    RadioGroup<AppLanguage>(
      groupValue: _draft.language,
      onChanged: (v) => setState(() => _draft = _draft.copyWith(language: v)),
      child: Column(
        children: [
          for (final language in AppLanguage.values)
            RadioListTile<AppLanguage>(
              value: language,
              title: Text(l10n.languageName(language)),
            ),
        ],
      ),
    ),
  ];

  /// [context] is the survey's own, under the previewed theme, so the
  /// headings follow the chosen color mode, not the app's current one.
  List<Widget> _displayStep(BuildContext context, AppLocalizations l10n) => [
    Text(l10n.textSize, style: Theme.of(context).textTheme.titleMedium),
    RadioGroup<TextSize>(
      groupValue: _draft.textSize,
      onChanged: (v) => setState(() => _draft = _draft.copyWith(textSize: v)),
      child: Column(
        children: [
          for (final size in TextSize.values)
            RadioListTile<TextSize>(
              value: size,
              title: Text(l10n.textSizeName(size)),
            ),
        ],
      ),
    ),
    const SizedBox(height: 16),
    Text(l10n.colorMode, style: Theme.of(context).textTheme.titleMedium),
    RadioGroup<ColorMode>(
      groupValue: _draft.colorMode,
      onChanged: (v) => setState(() => _draft = _draft.copyWith(colorMode: v)),
      child: Column(
        children: [
          for (final mode in ColorMode.values)
            RadioListTile<ColorMode>(
              value: mode,
              title: Text(l10n.colorModeName(mode)),
            ),
        ],
      ),
    ),
  ];
}
