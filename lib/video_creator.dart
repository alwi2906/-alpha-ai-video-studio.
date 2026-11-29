import 'dart:convert';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_full/return_code.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class VideoCreator {
  final ImagePicker _picker = ImagePicker();
  final FlutterTts _tts = FlutterTts();

  Future<File?> pickPhoto() async {
    final photo = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );

    if (photo == null) return null;

    return File(photo.path);
  }

  String _quote(String value) {
    return '"${value.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';
  }

  String _filterPath(String value) {
    return value
        .replaceAll(r'\', r'\\')
        .replaceAll(':', r'\:')
        .replaceAll("'", r"\'")
        .replaceAll(',', r'\,');
  }

  Future<File> createVideo({
    required File photo,
    required String narration,
    int durationSeconds = 20,
  }) async {
    if (!await photo.exists()) {
      throw Exception('Foto tidak ditemukan.');
    }

    final text = narration.trim();

    if (text.isEmpty) {
      throw Exception('Teks narasi belum diisi.');
    }

    final duration = durationSeconds.clamp(15, 30);

    final documents = await getApplicationDocumentsDirectory();

    final workDir = Directory(
      '${documents.path}/alpha_video_work',
    );

    await workDir.create(recursive: true);

    final audioFile = File('${workDir.path}/narration.wav');
    final captionFile = File('${workDir.path}/caption.txt');

    final outputFile = File(
      '${documents.path}/ALPHA_VIDEO_${DateTime.now().millisecondsSinceEpoch}.mp4',
    );

    // Membuat narasi suara berbahasa Indonesia.
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(0.48);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
    await _tts.awaitSynthCompletion(true);

    await _tts.synthesizeToFile(
      text,
      audioFile.path,
      true,
    );

    if (!await audioFile.exists() || await audioFile.length() == 0) {
      throw Exception(
        'Suara gagal dibuat. Periksa mesin Text-to-Speech Android.',
      );
    }

    // Membuat teks pendek untuk ditampilkan di video.
    final cleanCaption = text.replaceAll(
      RegExp(r'\s+'),
      ' ',
    );

    final caption = cleanCaption.length > 32
        ? '${cleanCaption.substring(0, 32)}...'
        : cleanCaption;

    await captionFile.writeAsString(
      caption,
      encoding: utf8,
    );

    // Efek zoom, teks, dan format video vertikal.
    final filter = "scale=720:1280:force_original_aspect_ratio=increase,"
        "crop=720:1280,"
        "zoompan=z='min(zoom+0.0005,1.12)':d=1:s=720x1280:fps=30,"
        "drawtext=fontfile=/system/fonts/Roboto-Regular.ttf:"
        "textfile='${_filterPath(captionFile.path)}':"
        "expansion=none:"
        "fontcolor=white:"
        "fontsize=32:"
        "box=1:"
        "boxcolor=black@0.55:"
        "boxborderw=18:"
        "x=(w-text_w)/2:"
        "y=h-text_h-120";

    final command = '-y '
        '-loop 1 -framerate 30 '
        '-i ${_quote(photo.path)} '
        '-i ${_quote(audioFile.path)} '
        '-vf ${_quote(filter)} '
        '-af apad '
        '-t $duration '
        '-r 30 '
        '-c:v mpeg4 -q:v 5 '
        '-pix_fmt yuv420p '
        '-c:a aac -b:a 128k '
        '${_quote(outputFile.path)}';

    final session = await FFmpegKit.execute(command);

    final returnCode = await session.getReturnCode();

    if (!ReturnCode.isSuccess(returnCode)) {
      final logs = await session.getOutput();

      throw Exception(
        'Gagal membuat video. Detail: ${logs ?? "Tidak ada log"}',
      );
    }

    if (!await outputFile.exists() || await outputFile.length() == 0) {
      throw Exception('File video tidak berhasil disimpan.');
    }

    return outputFile;
  }

  Future<void> shareVideo(File video) async {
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
