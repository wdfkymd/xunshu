import 'package:flutter_test/flutter_test.dart';
import 'package:xunshu/main.dart';

void main() {
  testWidgets('应用启动后显示发现页', (tester) async {
    await tester.pumpWidget(const AppRoot());
    await tester.pumpAndSettle();
    expect(find.text('发现'), findsWidgets);
    expect(find.text('书架'), findsOneWidget);
    expect(find.text('我的'), findsOneWidget);
  });
}
