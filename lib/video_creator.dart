import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class VideoCreator {
  static const String _apiBaseUrl =
      'https://upgraded-umbrella-wj776r6wvqcgqgw-8000.app.github.dev';

  final ImagePicker _picker = ImagePicker();

 Future&lt;File?&gt; pickPhoto() async {
    final photo = await _picker.pickImage(
      source: ImageSource.gallery,
 imageQuality: 90,
    );

    if (photo == null) return null;
    return File(photo.path);
  }

  Future&lt;File&gt; createVideo({
    required File photo,
    required String narration,
 }) async {
    if (!await photo.exists()) {
      throw Exception('Foto tidak ditemukan.');
    }

    final prompt = narration.trim();
    if (prompt.isEmpty) {
      throw Exception('Tuliskan gerakan yang ingin dibuat.');
    }

    final client = http.Client();
    try {
      final request = http.MultipartRequest(
        'POST',
 Uri.parse('$_apiBaseUrl/generate'),
      );
 request.fields['prompt'] = prompt;
      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          photo.path,
 filename: 'alpha_input.jpg',
        ),
      );

      final response = await client
          .send(request)
 .timeout(const Duration(minutes: 15));
      final bytes = await response.stream
          .toBytes()
 .timeout(const Duration(minutes: 15));

      if (response.statusCode != 200) {
        final body = utf8.decode(bytes, allowMalformed: true);
        var detail = body;
        try {
          final decoded = jsonDecode(body);
          if (decoded is Map && decoded['detail'] is String) {
 detail = decoded['detail'] as String;
          }
 } catch (_) {
          // Keep the original response text when it is not JSON.
        }
        throw Exception('Server AI (${response.statusCode}): $detail');
      }

      final contentType = response.headers['content-type'] ?? '';
      if (!contentType.toLowerCase().contains('video')) {
        throw Exception('Server tidak mengirim file video MP4.');
      }
      if (bytes.length &lt; 1024) {
        throw Exception('File video dari server kosong atau tidak lengkap.');
      }

      final documents = await getApplicationDocumentsDirectory();
      final outputFile = File(
        '${documents.path}/ALPHA_AI_VIDEO_${DateTime.now().millisecondsSinceEpoch}.mp4',
      );
      await outputFile.writeAsBytes(bytes, flush: true);

      if (!await outputFile.exists() || await outputFile.length() &lt; 1024) {
        throw Exception('Video gagal disimpan di perangkat.');
      }
      return outputFile;
 } on TimeoutException {
      throw Exception('Proses AI terlalu lama. Coba lagi beberapa saat.');
 } finally {
      client.close();
    }
  }

 Future&lt;void&gt; shareVideo(File video) async {
    if (!await video.exists()) {
      throw Exception('File video tidak ditemukan.');
    }

    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            video.path,
 mimeType: 'video/mp4',
          ),
        ],
 text: 'Video dibuat dengan ALPHA AI VIDEO STUDIO',
      ),
    );
  }
}
