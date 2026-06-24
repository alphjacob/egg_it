
import 'package:flutter_test/flutter_test.dart';
 
import 'package:egg_timer/main.dart';
 
void main() {
  testWidgets('Egg Timer app launches and shows presets', (WidgetTester tester) async {
    await tester.pumpWidget(const EggTimerApp());
 
    // The app title should be visible.
    expect(find.text('Egg Timer'), findsWidgets);
 
    // The three default presets should be visible.
    expect(find.text('Soft Boiled'), findsOneWidget);
    expect(find.text('Medium Boiled'), findsOneWidget);
    expect(find.text('Hard Boiled'), findsOneWidget);
 
    // Start button should be visible before starting.
    expect(find.text('Start'), findsOneWidget);
  });
}
 