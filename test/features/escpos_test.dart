import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mobile_pos/features/printer/escpos.dart';
import 'package:mobile_pos/features/printer/raster.dart';

void main() {
  test('baris kiri-kanan pas 32 kolom; teks panjang turun baris', () {
    final p = EscPos()
      ..row('Total', 'Rp 18.000')
      ..row('Nama barang yang sangat panjang sekali', 'Rp 1.000');
    final lines = String.fromCharCodes(p.bytes.skip(2)).split('\n')
      ..removeLast();
    expect(lines.first, 'Total${'Rp 18.000'.padLeft(27)}');
    expect(lines.every((l) => l.length <= 32), isTrue);
    expect(lines.last, 'Rp 1.000'.padLeft(32));
  });

  test('karakter non-ASCII diganti dan kata panjang dipotong', () {
    expect(EscPos.ascii('Kopi • ’é'), "Kopi - '?");
    expect(EscPos.wrap('a' * 40, 32), ['a' * 32, 'a' * 8]);
  });

  test('halaman tes diawali ESC @ dan diakhiri dorong kertas', () {
    final b = testPageBytes('RPP02N');
    expect(b.take(2), [0x1B, 0x40]);
    expect(b.sublist(b.length - 3), [0x1B, 0x64, 3]);
  });

  test(
    'raster: hitam jadi titik, transparan jadi putih, dikecilkan agar muat',
    () {
      final src = img.Image(width: 16, height: 1, numChannels: 4);
      for (var x = 0; x < 8; x++) {
        src.setPixelRgba(x, 0, 0, 0, 0, 255);
      }
      final r = rasterize(Uint8List.fromList(img.encodePng(src)))!;
      expect((r.widthBytes, r.height), (2, 1));
      expect(r.data, [0xFF, 0x00]);

      final big = img.Image(width: 1000, height: 500);
      final s = rasterize(Uint8List.fromList(img.encodePng(big)))!;
      expect((s.widthBytes, s.height), (32, 128));
      expect(rasterize(Uint8List.fromList([1, 2, 3])), isNull);
    },
  );

  test(
    'raster: PNG abu-abu 1 kanal dan abu-abu + alpha tidak jadi hitam semua',
    () {
      final gray = img.Image(width: 16, height: 1, numChannels: 1);
      for (var x = 0; x < 16; x++) {
        gray.getPixel(x, 0).r = x < 8 ? 0 : 255;
      }
      expect(rasterize(Uint8List.fromList(img.encodePng(gray)))!.data, [
        0xFF,
        0x00,
      ]);

      // Disusun dari byte mentah (abu, alpha): penulis piksel pustaka tidak mengisi gambar 2 kanal.
      // Kiri: hitam pekat; kanan: hitam tapi transparan.
      final grayAlpha = img.Image.fromBytes(
        width: 16,
        height: 1,
        numChannels: 2,
        bytes: Uint8List.fromList([
          for (var x = 0; x < 16; x++) ...[0, x < 8 ? 255 : 0],
        ]).buffer,
      );
      expect(rasterize(Uint8List.fromList(img.encodePng(grayAlpha)))!.data, [
        0xFF,
        0x00,
      ]);
    },
  );

  test(
    'raster: logo palet, 16-bit, dan abu-abu yang dikecilkan tetap benar',
    () {
      final palette = img.Image(
        width: 8,
        height: 1,
        numChannels: 3,
        withPalette: true,
      );
      palette.palette!
        ..setRgb(0, 255, 255, 255)
        ..setRgb(1, 0, 0, 0);
      for (var x = 0; x < 4; x++) {
        palette.getPixel(x, 0).index = 1;
      }
      expect(rasterize(img.encodePng(palette))!.data, [0xF0]);

      final deep = img.Image(
        width: 8,
        height: 1,
        numChannels: 3,
        format: img.Format.uint16,
      );
      for (var x = 4; x < 8; x++) {
        deep.setPixelRgb(x, 0, 65535, 65535, 65535);
      }
      expect(rasterize(img.encodePng(deep))!.data, [0xF0]);

      // 512 px: separuh kiri hitam, sisanya putih; dikecilkan jadi 256 px.
      final wide = img.Image.fromBytes(
        width: 512,
        height: 2,
        numChannels: 1,
        bytes: Uint8List.fromList([
          for (var i = 0; i < 1024; i++) i % 512 < 256 ? 0 : 255,
        ]).buffer,
      );
      final r = rasterize(img.encodePng(wide))!;
      expect(r.data.sublist(0, 32), [
        ...List.filled(16, 0xFF),
        ...List.filled(16, 0),
      ]);
    },
  );
}
