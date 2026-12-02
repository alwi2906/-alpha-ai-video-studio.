import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_ai_video_studio/main.dart';

void main() {
  testWidgets('AI VIDEO EXECUTOR tampil', (WidgetTester tester) async {
    await tester.pumpWidget(const AiVideoExecutorApp());

    expect(find.text('AI VIDEO EXECUTOR'), findsOneWidget);
    expect(find.text('BUAT VIDEO OTOMATIS'), findsOneWidget);
    expect(find.text('1. IDE VIDEO'), findsOneWidget);
  });
}
