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

  /// Upload image bytes (for web compatibility)
  Future<String?> uploadImageBytes(List<int> bytes, String filename) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(uploadUrl));
      request.fields['upload_preset'] = uploadPreset;
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: filename),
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
