import 'dart:io';
import 'dart:typed_data';

Future<Uint8List?> readLocalFileBytesImpl(String uriString) async {
  try {
    final file = File(Uri.parse(uriString).toFilePath());
    if (await file.exists()) {
      return await file.readAsBytes();
    }
  } catch (_) {}
  return null;
}
