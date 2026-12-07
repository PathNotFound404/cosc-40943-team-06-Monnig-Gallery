import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';

/// The search box on the Meteorite Database screen
/// (`UC-DAT-search-database`; dat.md, Components).
///
/// It calls [onSearch] with the box's text 300 ms after the last change
/// (step 4, 3a), at once on the keyboard's search key, and with '' at once
/// when the clear control is selected (3b). It accepts at most
/// [maxLength] characters, typed or pasted (3d). The text is never logged,
/// saved or restored (`DI-no-personal-data`, *a1).
class MeteoriteSearchField extends StatefulWidget {
  const MeteoriteSearchField({
    super.key,
    required this.controller,
    required this.onSearch,
  });

  /// How long typing must pause before a search starts.
  static const pause = Duration(milliseconds: 300);

  /// The longest search text (3d).
  static const maxLength = 100;

  /// Owned by the screen, so the text outlives this widget (8a, *a).
  final TextEditingController controller;

  final ValueChanged<String> onSearch;

  @override
  State<MeteoriteSearchField> createState() => _MeteoriteSearchFieldState();
}

class _MeteoriteSearchFieldState extends State<MeteoriteSearchField> {
  Timer? _pause;
  final _focus = FocusNode();

  @override
  void dispose() {
    _pause?.cancel();
    _focus.dispose();
    super.dispose();
  }

  /// Every change restarts the pause, so each pause sends at most one
  /// search (3a). The search uses the text as it is when the pause ends.
  void _changed(String _) {
    _pause?.cancel();
    _pause = Timer(
      MeteoriteSearchField.pause,
      () => widget.onSearch(widget.controller.text),
    );
  }

  /// The search key and the clear control cancel a pending pause first, so
  /// a pause never searches for text that is no longer in the box.
  void _searchNow(String text) {
    _pause?.cancel();
    widget.onSearch(text);
  }

  void _clear() {
    widget.controller.clear();
    _searchNow('');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextField(
      controller: widget.controller,
      focusNode: _focus,
      decoration: InputDecoration(
        labelText: l10n.searchHint,
        prefixIcon: const Icon(Icons.search),
        border: const OutlineInputBorder(),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.controller,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: l10n.searchClear,
                  icon: const Icon(Icons.clear),
                  onPressed: _clear,
                ),
        ),
      ),
      // Autocorrect and suggestions would rewrite meteorite names.
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.search,
      // A formatter rather than maxLength, so no counter is shown (3d).
      inputFormatters: [
        LengthLimitingTextInputFormatter(MeteoriteSearchField.maxLength),
      ],
      onChanged: _changed,
      onSubmitted: _searchNow,
      // A tap anywhere else, such as on a result, removes focus. Otherwise
      // the box would get focus back when the visitor returns from View
      // meteorite, and the list would scroll back up to it (8a).
      onTapOutside: (_) => _focus.unfocus(),
    );
  }
}
