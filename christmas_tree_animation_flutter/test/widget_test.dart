import 'package:flutter_test/flutter_test.dart';
import 'package:christmas_tree_animation_flutter/chime_audio.dart';
import 'package:christmas_tree_animation_flutter/main.dart';
import 'package:christmas_tree_animation_flutter/tree_scene.dart';

void main() {
  testWidgets('NoelApp renders HUD and dock controls', (WidgetTester tester) async {
    await tester.pumpWidget(const NoelApp());
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('NOËL'), findsNothing);
    expect(find.text('INTERACTIVE 3D FIR'), findsNothing);
    expect(find.text('Twinkle'), findsOneWidget);
    expect(find.text('Cascade'), findsOneWidget);
    expect(find.text('Breathe'), findsOneWidget);
    expect(find.text('Spiral'), findsOneWidget);
    expect(find.text('Snow'), findsOneWidget);
    expect(find.text('Breeze'), findsOneWidget);
    expect(find.text('Sparkle'), findsOneWidget);

    // Switch light mode
    await tester.tap(find.text('Cascade'));
    await tester.pump(const Duration(milliseconds: 50));

    // Trigger Grand Sparkle Cascade
    await tester.ensureVisible(find.text('Sparkle'));
    await tester.tap(find.text('Sparkle'));
    await tester.pump(const Duration(milliseconds: 50));
  });

  test('TreeScene builds expected geometry and responds to interactions', () {
    final audio = ChimeAudio()..soundEnabled = false;
    final scene = TreeScene(audio);

    expect(scene.ornaments.length, 46);
    expect(scene.gifts.length, 6);
    expect(scene.snowParticles.length, 420);
    expect(scene.fairyBulbs.length, greaterThan(150));
    expect(scene.sprigs.length, greaterThan(1500));

    // Trigger ornament and verify energy & pendulum velocity
    scene.triggerOrnament(0);
    expect(scene.ornaments[0].energy, 1.0);
    expect(scene.hintDismissed, isTrue);

    // Trigger grand cascade
    scene.triggerGrandCascade();
    expect(scene.starEnergy, 1.25);

    // Trigger gift bounce
    scene.triggerGift(0);
    expect(scene.gifts[0].bounceVel, 2.1);

    scene.dispose();
    audio.dispose();
  });
}
