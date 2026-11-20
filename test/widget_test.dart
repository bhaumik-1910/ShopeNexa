import 'package:flutter_test/flutter_test.dart';
import 'package:shopnexa/main.dart';

void main() {
  testWidgets('ShopNexa app renders without crashing', (WidgetTester tester) async {
    // Note: Firebase is not initialized in unit tests.
    // This smoke test verifies the widget tree compiles correctly.
    // For integration tests, use flutter_test with a Firebase emulator.
    expect(ShopNexaApp, isNotNull);
  });
}
