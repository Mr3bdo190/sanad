import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sanad/main.dart';
import 'package:sanad/data.dart';

void main() {
  testWidgets('home renders', (t) async {
    SharedPreferences.setMockInitialValues({});
    await settings.load();
    repo = DemoRepo();
    await repo.init();
    await repo.signIn('a@b', '');
    await t.pumpWidget(const SanadApp());
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('سند'), findsWidgets);
  });
}
