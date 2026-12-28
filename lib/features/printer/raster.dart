import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Gambar 1 bit per piksel untuk printer thermal (1 = titik hitam, bit tertinggi di kiri).
class RasterImage {
  const RasterImage(this.widthBytes, this.height, this.data);
  final int widthBytes;
  final int height;
  final Uint8List data;
}

/// Ubah JPEG/PNG/WebP jadi raster: dikecilkan agar muat, transparan dianggap putih. null bila bukan gambar.
RasterImage? rasterize(
  Uint8List bytes, {
  int maxWidth = 256,
  int maxHeight = 160,
}) {
  img.Image? src;
  try {
    src = img.decodeImage(bytes);
  } on Object {
    return null;
  }
  if (src == null) return null;
  final flat = _flattenOnWhite(src);
  var scale = 1.0;
  if (flat.width > maxWidth) scale = maxWidth / flat.width;
  if (flat.height * scale > maxHeight) scale = maxHeight / flat.height;
  final w = (flat.width * scale).round().clamp(1, maxWidth);
  final h = (flat.height * scale).round().clamp(1, maxHeight);
  final small = img.copyResize(
    flat,
    width: w,
    height: h,
    interpolation: img.Interpolation.average,
  );
  final widthBytes = (w + 7) ~/ 8;
  final data = Uint8List(widthBytes * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      // Ambang terang-gelap.
      if (small.getPixel(x, y).r < 158) {
        data[y * widthBytes + (x >> 3)] |= 0x80 >> (x & 7);
      }
    }
  }
  return RasterImage(widthBytes, h, data);
}

/// Jadikan RGB abu-abu di atas latar putih. Dibaca dari byte mentah: untuk gambar 1-2 kanal (abu-abu,
/// abu-abu + alpha) pembacaan per piksel pustaka `image` memberi nilai yang salah.
img.Image _flattenOnWhite(img.Image src) {
  final s = src.hasPalette || src.format != img.Format.uint8
      ? src.convert(format: img.Format.uint8, numChannels: 4)
      : src;
  final n = s.numChannels;
  final raw = s.toUint8List();
  final out = Uint8List(s.width * s.height * 3);
  for (var i = 0; i < s.width * s.height; i++) {
    final o = i * n;
    final value = n < 3
        ? raw[o].toDouble()
        : 0.299 * raw[o] + 0.587 * raw[o + 1] + 0.114 * raw[o + 2];
    final alpha = n.isEven ? raw[o + n - 1] / 255 : 1.0;
    final lum = (value * alpha + 255 * (1 - alpha)).round().clamp(0, 255);
    out.fillRange(i * 3, i * 3 + 3, lum);
  }
  return img.Image.fromBytes(
    width: s.width,
    height: s.height,
    numChannels: 3,
    bytes: out.buffer,
  );
}
