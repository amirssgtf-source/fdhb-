import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtf_downloader/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/path_provider');

  testWidgets('GTF Downloader starts and displays its home page', (tester) async {
    channel.setMockMethodCallHandler((call) async => '/tmp');
    await tester.pumpWidget(const GtfApp());
    await tester.pumpAndSettle();
    expect(find.text('GTF Downloader'), findsOneWidget);
    expect(find.text('شروع دانلود'), findsOneWidget);
  });
}
