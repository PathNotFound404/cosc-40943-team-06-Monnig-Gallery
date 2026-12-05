import 'meteorite.dart';

/// Name search over a list of meteorites, in memory (`UC-DAT-search-database`,
/// the *What matches* and *Sort order* notes; dat.md, Components).
///
/// Pure Dart. The screen passes the list it wants searched, so a filtered
/// list (`UC-DAT-filter-database`) is searched the same way.
abstract final class MeteoriteSearch {
  /// [text] lowercased, with each accented Latin letter turned into its base
  /// letter (`é` → `e`, `ß` → `ss`), and every character that is not a letter
  /// or digit dropped (spaces, hyphens, periods, apostrophes, parentheses,
  /// combining accent marks). A letter missing from the table is kept.
  static String fold(String text) {
    final out = StringBuffer();
    for (final rune in text.toLowerCase().runes) {
      final char = String.fromCharCode(rune);
      final base = _accents[char];
      if (base != null) {
        out.write(base);
      } else if (_letterOrDigit.hasMatch(char)) {
        out.write(char);
      }
    }
    return out.toString();
  }

  /// The meteorites in [meteorites] whose folded name contains the folded
  /// [text]: those whose name starts with it first, then the rest, each group
  /// in [Meteorite.compareForList] order.
  ///
  /// Returns null when [text] folds to empty, which means "no search" (3b,
  /// 3c). A meteorite with no name never matches (5c). Never throws.
  static List<Meteorite>? apply(List<Meteorite> meteorites, String text) {
    final query = fold(text);
    if (query.isEmpty) return null;
    final startsWith = <Meteorite>[];
    final contains = <Meteorite>[];
    for (final meteorite in meteorites) {
      final at = fold(meteorite.meteoriteName).indexOf(query);
      if (at == 0) {
        startsWith.add(meteorite);
      } else if (at > 0) {
        contains.add(meteorite);
      }
    }
    startsWith.sort(Meteorite.compareForList);
    contains.sort(Meteorite.compareForList);
    return [...startsWith, ...contains];
  }

  static final _letterOrDigit = RegExp(r'[\p{L}\p{N}]', unicode: true);

  /// Lowercase Latin-1 Supplement and Latin Extended-A letters and their base
  /// letters. Written by hand; no package (dat.md, Key decisions).
  static const _accents = <String, String>{
    // Latin-1 Supplement.
    'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'æ': 'ae',
    'ç': 'c',
    'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e',
    'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
    'ð': 'd', 'ñ': 'n',
    'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o',
    'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u',
    'ý': 'y', 'ÿ': 'y', 'þ': 'th', 'ß': 'ss',
    // Latin Extended-A.
    'ā': 'a', 'ă': 'a', 'ą': 'a',
    'ć': 'c', 'ĉ': 'c', 'ċ': 'c', 'č': 'c',
    'ď': 'd', 'đ': 'd',
    'ē': 'e', 'ĕ': 'e', 'ė': 'e', 'ę': 'e', 'ě': 'e',
    'ĝ': 'g', 'ğ': 'g', 'ġ': 'g', 'ģ': 'g',
    'ĥ': 'h', 'ħ': 'h',
    'ĩ': 'i', 'ī': 'i', 'ĭ': 'i', 'į': 'i', 'ı': 'i', 'ĳ': 'ij',
    'ĵ': 'j',
    'ķ': 'k', 'ĸ': 'k',
    'ĺ': 'l', 'ļ': 'l', 'ľ': 'l', 'ŀ': 'l', 'ł': 'l',
    'ń': 'n', 'ņ': 'n', 'ň': 'n', 'ŉ': 'n', 'ŋ': 'n',
    'ō': 'o', 'ŏ': 'o', 'ő': 'o', 'œ': 'oe',
    'ŕ': 'r', 'ŗ': 'r', 'ř': 'r',
    'ś': 's', 'ŝ': 's', 'ş': 's', 'š': 's', 'ſ': 's',
    'ţ': 't', 'ť': 't', 'ŧ': 't',
    'ũ': 'u', 'ū': 'u', 'ŭ': 'u', 'ů': 'u', 'ű': 'u', 'ų': 'u',
    'ŵ': 'w', 'ŷ': 'y',
    'ź': 'z', 'ż': 'z', 'ž': 'z',
  };
}
