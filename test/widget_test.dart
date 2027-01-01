import 'package:flutter_test/flutter_test.dart';
import 'package:gtf_downloader/main.dart';

void main() {
  testWidgets('GTF Downloader starts and displays its home page', (tester) async {
    await tester.pumpWidget(const GtfApp());
    await tester.pumpAndSettle();
    expect(find.text('GTF Downloader'), findsOneWidget);
    expect(find.text('شروع دانلود'), findsOneWidget);
  });
}
