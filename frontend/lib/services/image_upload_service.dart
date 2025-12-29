import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'dart:convert';
import '../constants/api_constants.dart';

class ImageUploadService {
  static String get uploadUrl => '$baseUrl/api/upload-image';

  /*************  ✨ Windsurf Command ⭐  *************/
  /// Uploads an image file to the server and returns the URL of the uploaded image.

  /// This function performs a POST request to the specified server upload URL
  /// with the provided image file. The file is added to the request as a multipart
  /// file part. The server is expected to return a JSON response containing the URL
  /// of the uploaded image.
  ///
  /// Returns:
  /// - A [String] containing the URL of the uploaded image if the upload is successful.
  /// - `null` if the upload fails or the server response is not as expected.
  ///
  /// Throws:
  /// - An [Exception] if there is an error in sending the request or processing the response.

  /*******  19d29a0b-f3fd-4d2d-a8bc-acd5b5812d6d  *******/
  static Future<String?> uploadImage(File file) async {
    final mimeType = lookupMimeType(file.path);
    final request = http.MultipartRequest('POST', Uri.parse(uploadUrl));

    request.files.add(
      await http.MultipartFile.fromPath(
        'image',
        file.path,
        contentType: mimeType != null ? MediaType.parse(mimeType) : null,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['url']; // URL returned from server
    }
    return null;
  }
}
