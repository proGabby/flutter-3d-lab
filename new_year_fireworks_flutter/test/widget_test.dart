import 'package:flutter_test/flutter_test.dart';
import 'package:new_year_fireworks_flutter/fireworks_audio.dart';
import 'package:new_year_fireworks_flutter/main.dart';
import 'package:new_year_fireworks_flutter/scene/fireworks_scene.dart';

void main() {
  testWidgets('NewYearFireworksApp renders Lumière 2027 HUD, mortar strip, and dock', (WidgetTester tester) async {
    await tester.pumpWidget(const NewYearFireworksApp());
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('2027'), findsNWidgets(2)); // Brand header + Mortar Pad 3
    expect(find.text('Willow'), findsOneWidget);
    expect(find.text('Crackers'), findsOneWidget);
    expect(find.text('Saturn'), findsOneWidget);
    expect(find.text('Crown'), findsOneWidget);
    expect(find.text('Fire'), findsOneWidget);
    expect(find.text('Orbit'), findsOneWidget);
    expect(find.text('Auto'), findsOneWidget);
    expect(find.text('Finale'), findsOneWidget);

    await tester.tap(find.text('Orbit'));
    await tester.pump(const Duration(milliseconds: 50));

    await tester.ensureVisible(find.text('Finale'));
    await tester.tap(find.text('Finale'));
    await tester.pump(const Duration(milliseconds: 50));
  });

  test('FireworksScene builds 5 barges, skyline, and simulates fuse -> rocket -> 2027 burst', () {
    final audio = FireworksAudio()..soundEnabled = false;
    final scene = FireworksScene(audio);

    expect(scene.barges.length, 5);
    expect(scene.buildings.length, 41);
    expect(scene.skyStars.length, 140);

    // Light pad 3 (2027 mortar) and step physics through fuse + flight + detonation
    scene.launchFromPad(2);
    expect(scene.burningFuses.length, 1);

    for (int i = 0; i < 110; i++) {
      scene.update(0.02, false, 800, 600);
    }

    expect(scene.stars.any((s) => s.alive), isTrue);
    expect(scene.smokes.any((m) => m.alive), isTrue);

    scene.dispose();
    audio.dispose();
  });
}
