// Builds the dark mode floor plan from the light one (docs/design/tour.md,
// "The floor plan has a dark mode picture").
//
//   cd app
//   dart run tool/build_dark_map.dart
//
// Reads:  app/assets/content/gallery-map.png
// Writes: app/assets/content/gallery-map-dark.png (overwriting it)
//
// Every pixel keeps its hue and has its lightness turned around: the white
// background becomes the dark theme's background, the dark walls become
// light, the pale rooms become dark rooms of the same color, and the purple
// marks become a lighter purple. Run it again whenever gallery-map.png
// changes, or when the dark theme's background changes, and commit the
// output. The tests check that both are still in step.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// The dark theme's background (`AppTheme.dark`'s `colorScheme.surface`),
/// which the light picture's white becomes, so the picture shows no box.
const darkMapBackground = 0xFF151218;

/// The light picture's ink, which the room and section names are drawn in
/// (`GalleryMapColors.standard.label`). Becomes [_inkLightness].
const _ink = 0xFF2A2438;

/// How light the ink becomes, in OKLab lightness (0 black, 1 white).
const _inkLightness = 0.92;

/// How much stronger pale colors are made, so the dark rooms are still told
/// apart by color. Only up to [_boostLimit]: strong colors stay as they are.
const _chromaBoost = 1.4;
const _boostLimit = 0.06;

final _background = _toOklab(darkMapBackground);
final _inkL = _toOklab(_ink).$1;
final _cache = <int, int>{};

/// [argb]'s dark mode color. Alpha is kept.
int darkMapColor(int argb) {
  final alpha = argb & 0xFF000000;
  final rgb = argb & 0x00FFFFFF;
  return alpha | (_cache[rgb] ??= _darken(rgb));
}

int _darken(int rgb) {
  final (l, a, b) = _toOklab(0xFF000000 | rgb);
  final (bgL, bgA, bgB) = _background;
  // White goes to the background's lightness and the ink to _inkLightness,
  // in a straight line.
  final k = (_inkLightness - bgL) / (1 - _inkL);
  final newL = (bgL + k * (1 - l)).clamp(0.0, 1.0);
  // Near-white also takes the background's slight tint, so white matches it
  // exactly.
  final w = ((l - 0.96) / 0.04).clamp(0.0, 1.0);
  final chroma = math.sqrt(a * a + b * b);
  final boost = chroma == 0
      ? 1.0
      : math.max(1.0, math.min(_chromaBoost, _boostLimit / chroma));
  return _fromOklab(
    newL,
    a * boost * (1 - w) + bgA * w,
    b * boost * (1 - w) + bgB * w,
  );
}

// OKLab (Björn Ottosson, 2020): lightness that matches what people see.

double _toLinear(int c) {
  final v = c / 255;
  return v <= 0.04045
      ? v / 12.92
      : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
}

int _fromLinear(double v) {
  final s = v <= 0.0031308 ? 12.92 * v : 1.055 * math.pow(v, 1 / 2.4) - 0.055;
  return (s * 255).round().clamp(0, 255);
}

double _cbrt(double v) =>
    v < 0 ? -math.pow(-v, 1 / 3).toDouble() : math.pow(v, 1 / 3).toDouble();

(double, double, double) _toOklab(int argb) {
  final r = _toLinear((argb >> 16) & 0xFF);
  final g = _toLinear((argb >> 8) & 0xFF);
  final b = _toLinear(argb & 0xFF);
  final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return (
    0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
  );
}

/// The sRGB color for an OKLab color. A color the screen cannot show is made
/// less strong, keeping its hue and lightness, rather than clipped.
int _fromOklab(double lightness, double a, double b) {
  var rgb = _linearRgb(lightness, a, b);
  if (!_inGamut(rgb)) {
    var low = 0.0, high = 1.0;
    for (var i = 0; i < 20; i++) {
      final mid = (low + high) / 2;
      if (_inGamut(_linearRgb(lightness, a * mid, b * mid))) {
        low = mid;
      } else {
        high = mid;
      }
    }
    rgb = _linearRgb(lightness, a * low, b * low);
  }
  final (r, g, bl) = rgb;
  return (_fromLinear(r) << 16) | (_fromLinear(g) << 8) | _fromLinear(bl);
}

bool _inGamut((double, double, double) rgb) {
  const e = 1e-6;
  final (r, g, b) = rgb;
  return r >= -e &&
      r <= 1 + e &&
      g >= -e &&
      g <= 1 + e &&
      b >= -e &&
      b <= 1 + e;
}

(double, double, double) _linearRgb(double lightness, double a, double b) {
  final l = math.pow(lightness + 0.3963377774 * a + 0.2158037573 * b, 3);
  final m = math.pow(lightness - 0.1055613458 * a - 0.0638541728 * b, 3);
  final s = math.pow(lightness - 0.0894841775 * a - 1.2914855480 * b, 3);
  return (
    4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
    -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
    -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
  );
}

// PNG: 8-bit RGB or RGBA, not interlaced, which is what the export gives.

/// A decoded picture: [pixels] as ARGB, row by row.
class PngPicture {
  PngPicture(this.width, this.height, this.pixels, {required this.hasAlpha});

  final int width;
  final int height;
  final Uint32List pixels;
  final bool hasAlpha;
}

PngPicture decodePng(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  var width = 0, height = 0, channels = 0;
  final compressed = BytesBuilder(copy: false);
  for (var i = 8; i < bytes.length;) {
    final length = data.getUint32(i);
    final type = String.fromCharCodes(bytes, i + 4, i + 8);
    final body = Uint8List.sublistView(bytes, i + 8, i + 8 + length);
    if (type == 'IHDR') {
      final h = ByteData.sublistView(body);
      width = h.getUint32(0);
      height = h.getUint32(4);
      final depth = body[8], color = body[9], interlace = body[12];
      if (depth != 8 || (color != 2 && color != 6) || interlace != 0) {
        throw FormatException(
          'Only 8-bit RGB or RGBA, not interlaced (depth $depth, '
          'color type $color, interlace $interlace)',
        );
      }
      channels = color == 6 ? 4 : 3;
    } else if (type == 'IDAT') {
      compressed.add(body);
    }
    i += 12 + length;
  }
  final raw = Uint8List.fromList(zlib.decode(compressed.takeBytes()));
  final stride = width * channels;
  final pixels = Uint32List(width * height);
  var previous = Uint8List(stride);
  for (var y = 0; y < height; y++) {
    final start = y * (stride + 1);
    final filter = raw[start];
    final row = Uint8List.fromList(raw.sublist(start + 1, start + 1 + stride));
    for (var x = 0; x < stride; x++) {
      final left = x >= channels ? row[x - channels] : 0;
      final up = previous[x];
      final upLeft = x >= channels ? previous[x - channels] : 0;
      row[x] =
          (row[x] +
              switch (filter) {
                0 => 0,
                1 => left,
                2 => up,
                3 => (left + up) >> 1,
                4 => _paeth(left, up, upLeft),
                _ => throw FormatException('Unknown PNG filter $filter'),
              }) &
          0xFF;
    }
    for (var x = 0; x < width; x++) {
      final p = x * channels;
      final alpha = channels == 4 ? row[p + 3] : 0xFF;
      pixels[y * width + x] =
          (alpha << 24) | (row[p] << 16) | (row[p + 1] << 8) | row[p + 2];
    }
    previous = row;
  }
  return PngPicture(width, height, pixels, hasAlpha: channels == 4);
}

int _paeth(int a, int b, int c) {
  final p = a + b - c;
  final pa = (p - a).abs(), pb = (p - b).abs(), pc = (p - c).abs();
  if (pa <= pb && pa <= pc) return a;
  return pb <= pc ? b : c;
}

Uint8List encodePng(PngPicture picture) {
  final channels = picture.hasAlpha ? 4 : 3;
  final stride = picture.width * channels;
  final raw = Uint8List(picture.height * (stride + 1));
  for (var y = 0; y < picture.height; y++) {
    final start = y * (stride + 1);
    raw[start] = 1; // Sub: the picture is mostly flat color.
    for (var x = 0; x < picture.width; x++) {
      final argb = picture.pixels[y * picture.width + x];
      final p = start + 1 + x * channels;
      raw[p] = (argb >> 16) & 0xFF;
      raw[p + 1] = (argb >> 8) & 0xFF;
      raw[p + 2] = argb & 0xFF;
      if (channels == 4) raw[p + 3] = (argb >> 24) & 0xFF;
    }
    for (var x = stride - 1; x >= channels; x--) {
      raw[start + 1 + x] =
          (raw[start + 1 + x] - raw[start + 1 + x - channels]) & 0xFF;
    }
  }
  final header = ByteData(13)
    ..setUint32(0, picture.width)
    ..setUint32(4, picture.height)
    ..setUint8(8, 8)
    ..setUint8(9, picture.hasAlpha ? 6 : 2);
  return (BytesBuilder(copy: false)
        ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        ..add(_chunk('IHDR', header.buffer.asUint8List()))
        ..add(_chunk('IDAT', ZLibCodec(level: 9).encode(raw)))
        ..add(_chunk('IEND', const [])))
      .takeBytes();
}

List<int> _chunk(String type, List<int> body) {
  final typed = [...type.codeUnits, ...body];
  final out = ByteData(12 + body.length);
  out.setUint32(0, body.length);
  for (var i = 0; i < typed.length; i++) {
    out.setUint8(4 + i, typed[i]);
  }
  out.setUint32(8 + body.length, _crc32(typed));
  return out.buffer.asUint8List();
}

final _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = c & 1 != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> bytes) {
  var c = 0xFFFFFFFF;
  for (final b in bytes) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}

/// The dark picture for [light]: every pixel through [darkMapColor].
PngPicture darkenPicture(PngPicture light) => PngPicture(
  light.width,
  light.height,
  Uint32List.fromList([for (final p in light.pixels) darkMapColor(p)]),
  hasAlpha: light.hasAlpha,
);

void main() {
  final appDir = File.fromUri(Platform.script).parent.parent;
  final light = File('${appDir.path}/assets/content/gallery-map.png');
  final dark = File('${appDir.path}/assets/content/gallery-map-dark.png');
  final picture = darkenPicture(decodePng(light.readAsBytesSync()));
  dark.writeAsBytesSync(encodePng(picture));
  final label = darkMapColor(_ink).toRadixString(16).toUpperCase();
  stdout
    ..writeln('Wrote ${dark.path} (${picture.width} × ${picture.height}).')
    ..writeln('Dark map label color (GalleryMapColors.dark.label): 0x$label');
}
