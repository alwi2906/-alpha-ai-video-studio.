import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class VideoCreator {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://YOUR-RENDER-SERVICE.onrender.com',
  );

  Future<File> createVideoFromText({
    required String prompt,
    required int duration,
    required String style,
  }) async {
    if (apiBaseUrl.contains('YOUR-RENDER-SERVICE')) {
      throw Exception('Server AI belum dipasang. Backend harus dideploy terlebih dahulu.');
    }
    final client = http.Client();
    try {
      final response = await client.post(
        Uri.parse('$apiBaseUrl/api/jobs'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'prompt': prompt,
          'duration': duration,
          'aspect_ratio': '9:16',
          'style': style,
        }),
      ).timeout(const Duration(seconds: 60));
      final body = utf8.decode(response.bodyBytes, allowMalformed: true);
      if (response.statusCode != 202) {
        throw Exception(_readError(body, response.statusCode));
      }
      final job = jsonDecode(body) as Map<String, dynamic>;
      final jobId = job['job_id'] as String?;
      if (jobId == null || jobId.isEmpty) {
        throw Exception('Server tidak mengembalikan ID pekerjaan.');
      }

      final deadline = DateTime.now().add(const Duration(minutes: 25));
      while (DateTime.now().isBefore(deadline)) {
        await Future.delayed(const Duration(seconds: 5));
        final statusResponse = await client.get(
          Uri.parse('$apiBaseUrl/api/jobs/$jobId'),
        ).timeout(const Duration(seconds: 60));
        final statusBody = utf8.decode(statusResponse.bodyBytes, allowMalformed: true);
        if (statusResponse.statusCode != 200) {
          throw Exception(_readError(statusBody, statusResponse.statusCode));
        }
        final status = jsonDecode(statusBody) as Map<String, dynamic>;
        final state = status['status']?.toString();
        if (state == 'failed') {
          throw Exception(status['message']?.toString() ?? 'Pembuatan video gagal.');
        }
        if (state == 'completed') {
          final download = await client.get(
            Uri.parse('$apiBaseUrl/api/jobs/$jobId/download'),
          ).timeout(const Duration(minutes: 5));
          if (download.statusCode != 200 || download.bodyBytes.length < 4096) {
            throw Exception('File MP4 tidak berhasil diunduh.');
          }
          final directory = await getApplicationDocumentsDirectory();
          final file = File(
            directory.path + '/AI_VIDEO_EXECUTOR_' +
            DateTime.now().millisecondsSinceEpoch.toString() + '.mp4',
          );
          await file.writeAsBytes(download.bodyBytes, flush: true);
          return file;
        }
      }
      throw Exception('Waktu pembuatan video habis. Coba lagi.');
    } on TimeoutException {
      throw Exception('Koneksi ke server terlalu lama. Coba lagi.');
    } finally {
      client.close();
    }
  }

  String _readError(String body, int statusCode) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['detail'] != null) {
        return 'Server ($statusCode): ' + decoded['detail'].toString();
      }
    } catch (_) {}
    return 'Server ($statusCode): $body';
  }

  Future<void> shareVideo(File video) async {
    if (!await video.exists()) throw Exception('File video tidak ditemukan.');
    await SharePlus.instance.share(ShareParams(
      files: [XFile(video.path, mimeType: 'video/mp4')],
      text: 'Video dibuat dengan AI VIDEO EXECUTOR',
    ));
  }
}
