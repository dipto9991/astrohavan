import 'package:astrohavan/main.dart';
import 'package:astrohavan/numerology.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('starts in English and switches to Bangla', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AstroHavanApp());
    expect(find.text('Log in'), findsOneWidget);

    await tester.tap(find.text('বাং'));
    await tester.pumpAndSettle();
    expect(find.text('লগ ইন'), findsOneWidget);
  });

  test('life path number', () {
    expect(lifePathNumber(DateTime(1990, 8, 15)), 33);
    expect(lifePathNumber(DateTime(2000, 9, 9)), 2);
    expect(lifePathNumber(DateTime(1992, 2, 6)), 11);
  });
}
