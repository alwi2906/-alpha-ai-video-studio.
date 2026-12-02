import 'package:flutter/material.dart';
import 'video_creator_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AiVideoExecutorApp());
}

class AiVideoExecutorApp extends StatelessWidget {
  const AiVideoExecutorApp({super.key});

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF8B5CF6);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AI VIDEO EXECUTOR',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080B14),
        colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      home: const VideoCreatorPage(),
    );
  }
}
