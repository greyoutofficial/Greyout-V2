import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:greyoutapp/services/cloudinary_service.dart';

void main() {
  final service = CloudinaryService();

  test('Rejects empty file upload', () async {
    final res = await service.uploadImageBytes([], 'empty.jpg');
    expect(res, isNull);
  });

  test('Rejects oversized file (> 5 MB)', () async {
    final oversized = Uint8List(CloudinaryService.maxUploadBytes + 1);
    // Valid JPEG header but oversized
    oversized[0] = 0xFF;
    oversized[1] = 0xD8;
    oversized[2] = 0xFF;
    final res = await service.uploadImageBytes(oversized, 'large.jpg');
    expect(res, isNull);
  });

  test('Rejects non-image extension (executable/script)', () async {
    final fakeJpg = Uint8List.fromList([
      0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0x00, 0x01,
    ]);
    final res = await service.uploadImageBytes(fakeJpg, 'payload.html');
    expect(res, isNull);
  });

  test('Rejects spoofed extension with invalid magic bytes', () async {
    final htmlBytes = '<script>alert(1)</script>'.codeUnits;
    final res = await service.uploadImageBytes(htmlBytes, 'evil.png');
    expect(res, isNull);
  });
}
