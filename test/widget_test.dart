import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_ai_video_studio/main.dart';

void main() {
  testWidgets('Alpha AI Video Studio tampil', (WidgetTester tester) async {
    await tester.pumpWidget(const AlphaVideoApp());

    expect(find.text('ALPHA AI'), findsOneWidget);
    expect(find.text('VIDEO STUDIO'), findsOneWidget);
    expect(find.text('BUAT VIDEO OTOMATIS'), findsOneWidget);
  });
}
