# NEW YEAR — 3D Skyline Fireworks (Flutter)

An interactive 3D New Year fireworks simulation over a waterfront city skyline, built in pure Flutter using custom 3D projection, `CustomPainter` rendering, planar water reflections, smoke trails, and synthesized WAV audio.

## Features

- **Tap-to-Launch 3D Sky Raycasting**: Tap anywhere in the sky to launch a custom firework shell toward that 3D point.
- **4 Shell Types**: *Peony* (spherical burst), *Willow* (drooping golden trails), *Ring* (tilted 3D ring + core), and *Crackle* (secondary micro-pop bursts).
- **3D Waterfront Skyline**: 31 procedural towers with lit window grids, rooftop spires, pulsing aviation beacons, and real-time dynamic illumination from nearby firework flashes.
- **Planar Water Reflections**: Mirrored skyline silhouettes and firework sparks on the harbor surface with horizontal wave-ripple distortion.
- **Smoke Trails & Additive Glow**: Drifting smoke puffs (`smokeImage`) and `BlendMode.plus` `drawAtlas` spark streaks/blooms.
- **4 ACES Color Palettes**: *Midnight Gold*, *Neon Harbor*, *Crimson & Champagne*, and *Aurora Frost*.
- **Synthesized Audio**: In-memory WAV launch whoosh, deep sub-bass boom, and crackle bursts via `FireworksAudio`.

## Getting Started

```bash
git clone https://github.com/proGabby/flutter-3d-lab.git
cd flutter-3d-lab/new_year_fireworks_flutter
flutter pub get
flutter run
```

Run static analysis and tests:

```bash
flutter analyze
flutter test
```
