import 'dart:io';

import 'package:flutter/material.dart';
import 'video_creator.dart';

class VideoCreatorPage extends StatefulWidget {
  const VideoCreatorPage({super.key});

  @override
  State&lt;VideoCreatorPage&gt; createState() =&gt; _VideoCreatorPageState();
}

class _VideoCreatorPageState extends State&lt;VideoCreatorPage&gt; {
  final VideoCreator creator = VideoCreator();
  final TextEditingController promptController = TextEditingController();

  File? selectedPhoto;
  File? generatedVideo;
  bool isProcessing = false;
  String status = 'Pilih foto untuk mulai membuat video AI.';

  Future&lt;void&gt; pickPhoto() async {
    try {
      final photo = await creator.pickPhoto();
      if (photo == null) return;
      setState(() {
        selectedPhoto = photo;
        generatedVideo = null;
        status = 'Foto berhasil dipilih.';
      });
    } catch (e) {
      showMessage('Gagal memilih foto: $e');
    }
  }

  Future&lt;void&gt; generateVideo() async {
    if (selectedPhoto == null) {
      showMessage('Pilih foto terlebih dahulu.');
      return;
    }
    if (promptController.text.trim().isEmpty) {
      showMessage('Tuliskan gerakan yang ingin dibuat.');
      return;
    }

    setState(() {
      isProcessing = true;
      generatedVideo = null;
      status = 'Mengirim foto ke AI Wan 2.2. Proses dapat memerlukan beberapa menit...';
    });

    try {
      final result = await creator.createVideo(
        photo: selectedPhoto!,
        narration: promptController.text,
      );
      if (!mounted) return;
      setState(() {
        generatedVideo = result;
        status = 'Video AI berhasil dibuat dan disimpan di perangkat.';
      });
      showMessage('Video ALPHA berhasil dibuat.');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        status = 'Pembuatan video gagal. Periksa koneksi server AI.';
      });
      showMessage('Terjadi kesalahan: $e');
    } finally {
      if (mounted) {
        setState(() =&gt; isProcessing = false);
      }
    }
  }

  Future&lt;void&gt; shareVideo() async {
    if (generatedVideo == null) return;
    try {
      await creator.shareVideo(generatedVideo!);
    } catch (e) {
      showMessage('Gagal membagikan video: $e');
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF090D19);
    const panel = Color(0xFF151C2E);
    const purple = Color(0xFF8B5CF6);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: Colors.white,
        title: const Text(
          'AI VIDEO CREATOR',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'ANIMASIKAN FOTO DENGAN AI',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'AI Wan 2.2 akan menggerakkan subjek pada foto asli berdasarkan instruksi kamu.',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 22),
            Container(
              height: 230,
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: purple.withValues(alpha: 0.4)),
              ),
              child: selectedPhoto == null
                  ? InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: isProcessing ? null : pickPhoto,
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_photo_alternate, color: purple, size: 55),
                            SizedBox(height: 12),
                            Text(
                              'PILIH FOTO DARI GALERI',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.file(
                        selectedPhoto!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: isProcessing ? null : pickPhoto,
              icon: const Icon(Icons.photo_library),
              label: const Text('GANTI FOTO'),
            ),
            const SizedBox(height: 22),
            const Text(
              'GERAKAN YANG DIINGINKAN',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: promptController,
              enabled: !isProcessing,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Contoh: orang dalam foto tersenyum, berkedip, lalu melambaikan tangan. Kamera bergerak perlahan.',
                hintStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: panel,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Durasi keluaran model saat ini sekitar 3,5 detik.',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: isProcessing ? null : generateVideo,
                icon: isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.movie_creation),
                label: Text(
                  isProcessing ? 'SEDANG DIPROSES AI...' : 'ANIMASIKAN FOTO',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: purple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                status,
                style: const TextStyle(color: Colors.white70),
              ),
            ),
            if (generatedVideo != null) ...[
              const SizedBox(height: 18),
              const Text(
                'VIDEO SELESAI DIBUAT',
                style: TextStyle(
                  color: Colors.greenAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: shareVideo,
                icon: const Icon(Icons.share),
                label: const Text('BAGIKAN VIDEO'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
