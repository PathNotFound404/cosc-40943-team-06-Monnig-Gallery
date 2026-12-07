import 'dart:math';

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'full_screen_photo_page.dart';

/// A meteorite's photos, one page each, in catalog order. The first page is
/// the hero (`UC-DAT-view-meteorite` steps 4–6).
///
/// With no photos it is one placeholder (4a), and with one photo it has no
/// controls (5a). Previous and Next do what a swipe does, for visitors who
/// cannot swipe (the use case's *Accessibility* note).
class PhotoGallery extends StatefulWidget {
  const PhotoGallery({super.key, required this.name, required this.images});

  /// The meteorite's name as shown, for the photos' labels.
  final String name;

  /// Asset paths.
  final List<String> images;

  @override
  State<PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<PhotoGallery> {
  final _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int index) => _pages.animateToPage(
    index,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeInOut,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final screen = MediaQuery.sizeOf(context);
    final count = widget.images.length;
    // At most half the screen, so the text is in reach in landscape too.
    final height = min(screen.width * 3 / 4, screen.height / 2);

    return Column(
      children: [
        SizedBox(
          height: height,
          child: count == 0
              ? const PhotoPlaceholder()
              : PageView.builder(
                  controller: _pages,
                  itemCount: count,
                  onPageChanged: (index) => setState(() => _index = index),
                  itemBuilder: (context, index) => _Photo(
                    path: widget.images[index],
                    label: l10n.photoLabel(widget.name, index + 1, count),
                  ),
                ),
        ),
        if (count > 1)
          Row(
            children: [
              IconButton(
                tooltip: l10n.previous,
                icon: const Icon(Icons.chevron_left),
                onPressed: _index == 0 ? null : () => _goTo(_index - 1),
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.photoPosition(_index + 1, count),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.next,
                icon: const Icon(Icons.chevron_right),
                onPressed: _index == count - 1 ? null : () => _goTo(_index + 1),
              ),
            ],
          ),
      ],
    );
  }
}

/// One photo. It opens full screen (5b) once it has loaded; until then, or if
/// it fails, the placeholder is in its place and opens nothing (4c).
class _Photo extends StatelessWidget {
  const _Photo({required this.path, required this.label});

  final String path;
  final String label;

  @override
  Widget build(BuildContext context) {
    // On the tab's own navigator: ListenButton stops reading when a screen
    // covers its route (FR-TTS-stop-on-leave).
    void open() => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FullScreenPhotoPage(imagePath: path, label: label),
      ),
    );

    return Image.asset(
      path,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
          frame == null && !wasSynchronouslyLoaded
          ? PhotoPlaceholder(label: label)
          : Semantics(
              container: true,
              image: true,
              button: true,
              label: label,
              onTap: open,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: open,
                child: SizedBox.expand(child: child),
              ),
            ),
      errorBuilder: (context, error, stackTrace) => const PhotoPlaceholder(),
    );
  }
}

/// Fills the place of a photo that does not exist, is loading or failed.
class PhotoPlaceholder extends StatelessWidget {
  const PhotoPlaceholder({super.key, this.label});

  /// The screen-reader label. Defaults to "No photo available".
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      image: true,
      label: label ?? AppLocalizations.of(context).noPhoto,
      child: ColoredBox(
        color: colors.surfaceContainerHighest,
        child: Center(
          child: Icon(
            Icons.image_outlined,
            size: 64,
            color: colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
