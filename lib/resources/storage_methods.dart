import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class StorageMethods {
  static const String _cloudName = 'oh0awpaj';
  static const String _uploadPreset = 'instagram_clone';

  Future<String> uploadImageToStorage(
      String childName, Uint8List file, bool isPost) async {
    final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload');

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..fields['folder'] = childName
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          file,
          filename: 'upload.jpg',
        ),
      );

    final response = await request.send();
    final responseData = await response.stream.bytesToString();
    final jsonResponse = jsonDecode(responseData);

    if (response.statusCode == 200) {
      return jsonResponse['secure_url'] as String;
    } else {
      throw Exception(jsonResponse['error']['message']);
    }
  }

  Future<String> uploadVideoToStorage(
      String childName, Uint8List file) async {
    final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/video/upload');

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..fields['folder'] = childName
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          file,
          filename: 'upload.mp4',
        ),
      );

    final response = await request.send();
    final responseData = await response.stream.bytesToString();
    final jsonResponse = jsonDecode(responseData);

    if (response.statusCode == 200) {
      return jsonResponse['secure_url'] as String;
    } else {
      throw Exception(jsonResponse['error']['message']);
    }
  }
}