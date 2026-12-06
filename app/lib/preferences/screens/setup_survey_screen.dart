import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../preferences.dart';
import 'preference_labels.dart';
import 'preference_preview.dart';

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
/// A first launch that cannot save still opens the tabs, and says so (6a).
class SetupSurveyScreen extends StatefulWidget {
  const SetupSurveyScreen({super.key, required this.mode});

  final SurveyMode mode;

  @override
  State<SetupSurveyScreen> createState() => _SetupSurveyScreenState();
}

class _SetupSurveyScreenState extends State<SetupSurveyScreen> {
  late VisitorPreferences _draft;
  int _step = 0;
  bool _finishing = false;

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
    // A second tap while the first save is running does nothing.
    if (_finishing) return;
    setState(() => _finishing = true);
    // Both are read now: saving replaces this screen with the tabs.
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final saved = await context.read<Preferences>().completeSetupSurvey(
      answers,
    );
    final isRetake = widget.mode == SurveyMode.retake;
    if (isRetake) navigator.pop();
    if (!saved) {
      // In the language just chosen (6a2).
      final l10n = lookupAppLocalizations(Locale(answers.language.code));
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isRetake ? l10n.settingsSaveFailed : l10n.surveySaveFailed,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Live preview: this screen alone shows the choices before they are saved
    // (`UC-PREF-first-launch-survey`, "Live preview").
    return PreferencePreview(preferences: _draft, builder: _buildSurvey);
  }

  Widget _buildSurvey(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isFirstLaunch = widget.mode == SurveyMode.firstLaunch;

    // Device Back on the second screen returns to the first (5b). On the first
    // screen it leaves the app on first launch, or cancels a retake (*a).
    // While Finish is saving, nothing else may close the survey: it closes
    // itself when the save ends.
    return PopScope(
      canPop: _step == 0 && !_finishing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_finishing) setState(() => _step = 0);
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          actions: [
            TextButton(
              onPressed: _finishing
                  ? null
                  : isFirstLaunch
                  // Skip keeps answers already given, defaults for the rest
                  // (*a1).
                  ? () => _finish(_draft)
                  : () => Navigator.of(context).pop(),
              child: Text(isFirstLaunch ? l10n.skip : l10n.cancel),
            ),
          ],
        ),
        // The title scrolls with the choices so large text is never cut off
        // (`USE-text-scaling`).
        body: SingleChildScrollView(
          // Each step starts at the top.
          key: ValueKey(_step),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  _step == 0
                      ? l10n.surveyLanguageTitle
                      : l10n.surveyDisplayTitle,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 16),
              ...(_step == 0
                  ? _languageStep(l10n)
                  : _displayStep(context, l10n)),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            // The buttons stack when large text leaves no room side by side.
            child: OverflowBar(
              alignment: _step == 0
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: 8,
              overflowSpacing: 8,
              children: [
                if (_step == 1)
                  OutlinedButton(
                    onPressed: () => setState(() => _step = 0),
                    child: Text(l10n.back),
                  ),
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
              title: Row(
                children: [
                  // Decoration: only the name is read (`UI-language-picker`).
                  ExcludeSemantics(child: Text(l10n.languageFlag(language))),
                  const SizedBox(width: 12),
                  Flexible(child: Text(l10n.languageName(language))),
                ],
              ),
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
