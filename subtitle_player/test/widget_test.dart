import 'package:flutter_test/flutter_test.dart';
import 'package:subtitle_player/main.dart';

void main() {
  testWidgets('App loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const SubtitleTtsApp());
    expect(find.text('Subtitle TTS Player'), findsOneWidget);
  });
}
