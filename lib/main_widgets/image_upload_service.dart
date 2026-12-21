import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import '../config/api_config.dart';
import '../config/token_storage.dart';

class ImageUploadService {
  static Future<String?> pickAndUpload({
    ImageSource source = ImageSource.gallery,
    String prefix = 'avatar',
    double maxWidth = 1024,
  }) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, maxWidth: maxWidth);
    if (picked == null) return null;
    return uploadFile(picked.path, prefix: prefix);
  }

  static MediaType? _imageContentType(String filePath) {
    final p = filePath.toLowerCase();
    if (p.endsWith('.jpg') || p.endsWith('.jpeg')) {
      return MediaType('image', 'jpeg');
    }
    if (p.endsWith('.png')) return MediaType('image', 'png');
    if (p.endsWith('.gif')) return MediaType('image', 'gif');
    if (p.endsWith('.webp')) return MediaType('image', 'webp');
    if (p.endsWith('.bmp')) return MediaType('image', 'bmp');
    if (p.endsWith('.heic')) return MediaType('image', 'heic');
    if (p.endsWith('.heif')) return MediaType('image', 'heif');
    return null;
  }

  static Future<String?> uploadFile(
    String filePath, {
    String prefix = 'avatar',
  }) async {
    final token = await getToken();
    if (token == null) return null;

    final uri = Uri.parse('${ApiConfig.baseUrl}/upload');
    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.fields['prefix'] = prefix;
    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        filePath,
        contentType: _imageContentType(filePath),
      ),
    );

    final response = await request.send();
    if (response.statusCode != 200) return null;

    final body = await response.stream.bytesToString();
    final data = jsonDecode(body) as Map<String, dynamic>;
    return data['url'] as String?;
  }
}
