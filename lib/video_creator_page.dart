import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'video_creator.dart';

class VideoCreatorPage extends StatefulWidget {
  const VideoCreatorPage({super.key});
  @override
  State<VideoCreatorPage> createState() => _VideoCreatorPageState();
}

class _VideoCreatorPageState extends State<VideoCreatorPage> {
  final creator = VideoCreator();
  final promptController = TextEditingController();
  VideoPlayerController? player;
  File? output;
  bool processing = false;
  int duration = 12;
  String style = 'cinematic realistic';
  String status = 'Tulis ide video, lalu tekan BUAT VIDEO.';
  static const purple = Color(0xFF9B7BFF);
  static const panel = Color(0xFF151A2A);

  @override
  void dispose() {
    promptController.dispose();
    player?.dispose();
    super.dispose();
  }

  Future<void> generate() async {
    final prompt = promptController.text.trim();
    if (prompt.length < 8) {
      message('Tulis ide video minimal 8 karakter.');
      return;
    }
    setState(() { processing = true; output = null; status = 'Mengirim ide ke mesin AI...'; });
    await player?.dispose();
    player = null;
    try {
      final file = await creator.createVideoFromText(prompt: prompt, duration: duration, style: style);
      final controller = VideoPlayerController.file(file);
      await controller.initialize();
      if (!mounted) { await controller.dispose(); return; }
      setState(() { output = file; player = controller; status = 'Video MP4 berhasil dibuat dan disimpan.'; });
      await controller.setLooping(true);
      await controller.play();
    } catch (error) {
      if (mounted) setState(() => status = 'Belum berhasil: $error');
    } finally {
      if (mounted) setState(() => processing = false);
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
  }

  Widget sectionTitle(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 10, top: 22),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF080B14),
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('AI VIDEO EXECUTOR', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
          Text('TEXT TO VIDEO • AUTOMATIC STUDIO', style: TextStyle(fontSize: 9, color: purple, letterSpacing: 1.5)),
        ]),
        actions: const [Padding(padding: EdgeInsets.only(right: 16), child: Icon(Icons.auto_awesome, color: purple))],
      ),
      body: SafeArea(child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF5135A8), Color(0xFF1C2444)],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('IDE TO VIDEO', style: TextStyle(fontSize: 10, letterSpacing: 2, color: Colors.white70)),
              SizedBox(height: 10),
              Text('Ceritakan idemu.\nAI membuat videonya.', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900, height: 1.15)),
              SizedBox(height: 10),
              Text('Naskah, klip bergerak, narasi, subtitle, dan MP4 dalam satu alur.',
                style: TextStyle(color: Colors.white70, height: 1.45)),
            ]),
          ),
          sectionTitle('1. IDE VIDEO', 'Jelaskan video yang ingin dibuat'),
          TextField(
            controller: promptController, minLines: 4, maxLines: 7, enabled: !processing,
            decoration: InputDecoration(
              hintText: 'Contoh: Buat video sinematik tentang anak kucing yang menjelajahi kota futuristik pada malam hari...',
              filled: true, fillColor: panel,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          sectionTitle('2. DURASI', 'Durasi awal untuk versi pertama'),
          Wrap(spacing: 8, children: [12, 16, 20].map((value) => ChoiceChip(
            label: Text('$value detik'), selected: duration == value,
            onSelected: processing ? null : (_) => setState(() => duration = value),
            selectedColor: purple,
          )).toList()),
          sectionTitle('3. GAYA VISUAL', 'Pilih tampilan video'),
          DropdownButtonFormField<String>(
            initialValue: style, dropdownColor: panel,
            decoration: InputDecoration(filled: true, fillColor: panel,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
            items: const [
              DropdownMenuItem(value: 'cinematic realistic', child: Text('Sinematik realistis')),
              DropdownMenuItem(value: '3D animated cartoon', child: Text('Kartun 3D')),
              DropdownMenuItem(value: 'anime cinematic', child: Text('Anime')),
              DropdownMenuItem(value: 'documentary realistic', child: Text('Dokumenter')),
            ],
            onChanged: processing ? null : (value) => setState(() => style = value ?? style),
          ),
          const SizedBox(height: 24),
          SizedBox(height: 56, child: FilledButton.icon(
            onPressed: processing ? null : generate,
            icon: processing ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.movie_creation_outlined),
            label: Text(processing ? 'AI SEDANG MEMBUAT VIDEO...' : 'BUAT VIDEO OTOMATIS',
              style: const TextStyle(fontWeight: FontWeight.bold)),
            style: FilledButton.styleFrom(backgroundColor: purple, foregroundColor: Colors.white),
          )),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.info_outline, color: purple), const SizedBox(width: 10),
              Expanded(child: Text(status, style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.5))),
            ]),
          ),
          if (player != null && output != null) ...[
            sectionTitle('VIDEO HASIL', 'Pratinjau video MP4'),
            ClipRRect(borderRadius: BorderRadius.circular(16),
              child: AspectRatio(aspectRatio: player!.value.aspectRatio, child: VideoPlayer(player!))),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: () => player!.value.isPlaying ? player!.pause() : player!.play(),
                icon: Icon(player!.value.isPlaying ? Icons.pause : Icons.play_arrow), label: const Text('Putar / Jeda'))),
              const SizedBox(width: 8),
              Expanded(child: FilledButton.icon(
                onPressed: () async { try { await creator.shareVideo(output!); } catch (e) { message('Gagal membagikan video: $e'); } },
                icon: const Icon(Icons.share), label: const Text('Bagikan MP4'))),
            ]),
          ],
          const SizedBox(height: 24),
          const Center(child: Text('AI VIDEO EXECUTOR • ANDROID',
            style: TextStyle(color: Colors.white30, fontSize: 10, letterSpacing: 1))),
        ],
      )),
    );
  }
}
