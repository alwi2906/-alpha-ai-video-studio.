import 'package:flutter/material.dart';
import 'video_creator_page.dart';

void main() {
  runApp(const AlphaVideoApp());
}

const Color bg = Color(0xFF090D19);
const Color panel = Color(0xFF151C2E);
const Color purple = Color(0xFF8B5CF6);
const Color muted = Color(0xFF9CA3AF);

class AlphaVideoApp extends StatelessWidget {
  const AlphaVideoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ALPHA AI VIDEO STUDIO',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: purple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int selectedTab = 0;
  bool facebook = true;
  bool youtube = true;
  bool autoMode = true;
  bool isGenerating = false;

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> createVideo() async {
    if (isGenerating) return;

    if (!facebook && !youtube) {
      showMessage('Pilih minimal satu platform publikasi.');
      return;
    }

    setState(() => isGenerating = true);

    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;

    setState(() => isGenerating = false);

    showMessage(
      'Dashboard siap. Mesin AI akan dihubungkan pada tahap berikutnya.',
    );
  }

  Widget header() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: purple.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.auto_awesome,
            color: purple,
            size: 29,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ALPHA AI',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              Text(
                'VIDEO STUDIO',
                style: TextStyle(
                  color: purple,
                  fontSize: 11,
                  letterSpacing: 3,
                ),
              ),
            ],
          ),
        ),
        const Icon(Icons.account_circle_outlined, size: 30),
      ],
    );
  }

  Widget heroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF5532B9), Color(0xFF222044)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR PERSONAL AI CREATOR',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 2,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'Create Amazing\nVideos with AI',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Buat video pendek secara otomatis untuk media sosial.',
            style: TextStyle(
              color: Colors.white70,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: isGenerating
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const VideoCreatorPage(),
                        ),
                      );
                    },
              icon: isGenerating
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(
                isGenerating ? 'MEMPROSES...' : 'BUAT VIDEO OTOMATIS',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF43248C),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget titleSection(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget settingsCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(17),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('JENIS KONTEN', style: TextStyle(color: muted, fontSize: 11)),
          SizedBox(height: 6),
          Text(
            'Campuran - dipilih otomatis oleh AI',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          Divider(height: 25, color: Colors.white12),
          Text('DURASI VIDEO', style: TextStyle(color: muted, fontSize: 11)),
          SizedBox(height: 6),
          Text('15–30 detik', style: TextStyle(fontWeight: FontWeight.w600)),
          Divider(height: 25, color: Colors.white12),
          Text('FORMAT', style: TextStyle(color: muted, fontSize: 11)),
          SizedBox(height: 6),
          Text('Vertikal 9:16', style: TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget platformCard({
    required String name,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Icon(icon, color: purple, size: 27),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: purple,
          ),
        ],
      ),
    );
  }

  Widget autoCard() {
    return Container(
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(15),
      ),
      child: SwitchListTile(
        value: autoMode,
        onChanged: (value) => setState(() => autoMode = value),
        activeThumbColor: purple,
        title: const Text(
          'Mode otomatis',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: const Text(
          'Aktifkan alur pembuatan dan publikasi otomatis',
          style: TextStyle(color: muted, fontSize: 11),
        ),
      ),
    );
  }

  Widget featureItem(IconData icon, String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: purple, size: 27),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(color: muted, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget historyCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(17),
      ),
      child: const Column(
        children: [
          Icon(Icons.video_library_outlined, size: 40, color: muted),
          SizedBox(height: 10),
          Text(
            'Belum ada video',
            style: TextStyle(color: muted),
          ),
          SizedBox(height: 5),
          Text(
            'Video yang dibuat akan muncul di sini.',
            style: TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget dashboard() {
    return ListView(
      padding: const EdgeInsets.all(19),
      children: [
        header(),
        const SizedBox(height: 28),
        heroCard(),
        const SizedBox(height: 28),
        titleSection('AI VIDEO SETTINGS', 'Pengaturan pembuatan video'),
        settingsCard(),
        const SizedBox(height: 26),
        titleSection('SOCIAL MEDIA', 'Pilih tujuan publikasi video'),
        platformCard(
          name: 'Facebook Reels',
          icon: Icons.facebook,
          value: facebook,
          onChanged: (v) => setState(() => facebook = v),
        ),
        platformCard(
          name: 'YouTube Shorts',
          icon: Icons.play_circle_fill,
          value: youtube,
          onChanged: (v) => setState(() => youtube = v),
        ),
        autoCard(),
        const SizedBox(height: 27),
        titleSection('AI FEATURES', 'Fitur studio'),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            featureItem(
                Icons.edit_note, 'AI Script', 'Menulis cerita otomatis'),
            featureItem(Icons.movie, 'AI Video', 'Membuat visual video'),
            featureItem(Icons.record_voice_over, 'AI Voice', 'Narasi otomatis'),
            featureItem(Icons.subtitles, 'AI Subtitle', 'Subtitle otomatis'),
            featureItem(Icons.schedule, 'Auto Schedule', 'Jadwal publikasi'),
            featureItem(Icons.cloud_upload, 'Auto Upload', 'Publikasi video'),
          ],
        ),
        const SizedBox(height: 27),
        titleSection('VIDEO HISTORY', 'Riwayat video kamu'),
        historyCard(),
        const SizedBox(height: 25),
        const Center(
          child: Text(
            'ALPHA AI VIDEO STUDIO • VERSION 1.0',
            style: TextStyle(color: Colors.white30, fontSize: 10),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget placeholderPage(String title, IconData icon, String description) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 65, color: purple),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      dashboard(),
      placeholderPage(
        'Video Studio',
        Icons.movie_creation_outlined,
        'Video yang dihasilkan akan dikelola di halaman ini.',
      ),
      placeholderPage(
        'Pengaturan',
        Icons.settings_outlined,
        'Pengaturan akun dan koneksi media sosial.',
      ),
    ];

    return Scaffold(
      body: SafeArea(child: pages[selectedTab]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: panel,
        indicatorColor: purple.withValues(alpha: 0.25),
        selectedIndex: selectedTab,
        onDestinationSelected: (index) {
          setState(() => selectedTab = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.video_library_outlined),
            label: 'Videos',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
