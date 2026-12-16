import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

/// Cloudinary upload service.
/// Mirrors: Upload logic from UploadDocumentFragment and AddPostFragment.
class CloudinaryService {
  static const String cloudName = 'drtlqqzzk';
  static const String uploadPreset = 'greyoutpreset';
  static const String uploadUrl =
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload';

  /// Upload an image file to Cloudinary and return the URL
  Future<String?> uploadImage(XFile imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      return uploadImageBytes(bytes, imageFile.name);
    } catch (e) {
      return null;
    }
  }

  static const int maxUploadBytes = 5 * 1024 * 1024; // 5 MB limit
  static const Set<String> _allowedExtensions = {
    'jpg', 'jpeg', 'png', 'webp', 'gif',
  };

  bool _hasValidImageSignature(List<int> bytes) {
    if (bytes.length < 12) return false;
    // JPEG: FF D8 FF
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) return true;
    // PNG: 89 50 4E 47 0D 0A 1A 0A
    if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) return true;
    // GIF: 47 49 46 38
    if (bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46 && bytes[3] == 0x38) return true;
    // WEBP: RIFF....WEBP
    if (bytes[0] == 0x52 && bytes[1] == 0x49 && bytes[2] == 0x46 && bytes[3] == 0x46 &&
        bytes[8] == 0x57 && bytes[9] == 0x45 && bytes[10] == 0x42 && bytes[11] == 0x50) {
      return true;
    }
    return false;
  }

  /// Upload image bytes (for web compatibility) with size & magic-byte validation
  Future<String?> uploadImageBytes(List<int> bytes, String filename) async {
    try {
      if (bytes.isEmpty || bytes.length > maxUploadBytes) {
        return null;
      }
      final safeName = filename.split(RegExp(r'[/\\]')).last.trim();
      final ext = safeName.contains('.') ? safeName.split('.').last.toLowerCase() : '';
      if (!_allowedExtensions.contains(ext) || !_hasValidImageSignature(bytes)) {
        return null;
      }

      final request = http.MultipartRequest('POST', Uri.parse(uploadUrl));
      request.fields['upload_preset'] = uploadPreset;
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: safeName),
      );

      final response = await request.send();
      if (response.statusCode == 200) {
        final responseBody = await response.stream.bytesToString();
        final jsonData = json.decode(responseBody);
        return jsonData['secure_url'] as String?;
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
