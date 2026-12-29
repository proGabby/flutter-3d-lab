# 2027 · LUMIÈRE — Interactive 3D New Year Fireworks (Flutter)

An interactive 3D New Year 2027 fireworks & firecracker simulation over a midnight harbour skyline, built in pure Flutter using custom 3D projection, depth-sorted `CustomPainter` rendering (`Vertices.raw`, `drawAtlas`, and `BlendMode.plus`), planar water reflections, burning fuses, and synthesized WAV audio.

## Preview

<p align="center">
  <img src="docs/screenshot.jpg" alt="2027 · LUMIÈRE — Interactive 3D Fireworks Screenshot" width="300" />
  &nbsp;&nbsp;&nbsp;
  <img src="docs/demo.gif" alt="2027 · LUMIÈRE — Interactive 3D Fireworks Demo" width="300" />
</p>

<p align="center">
  <a href="docs/demo.mp4">Watch full HD recording (MP4)</a>
</p>

## Features

- **5 Interactive 3D Launch Boats & Mortar Strip**: Tap any of the 5 floating harbour boats in 3D—or use the 5 mortar pads (**Willow**, **Crackers**, **2027**, **Saturn**, **Crown**) or keys `1–5` / `Space`—to light burning fuses with muzzle blasts.
- **Tap, Hold-to-Charge & Swipe Firecrackers**:
  - **Tap sky** to ignite the nearest launch boat toward your target.
  - **Hold** to charge the circular fuse reticle (*Igniting Fuse* → *Mega Shell* → *Supernova Salvo* across 3 boats).
  - **Swipe** in **Fire** mode for rapid-fire braided cracker pops.
  - **Finale (`F`)** launches a synchronized multi-boat New Year salvo.
- **3D Waterfront Skyline & Harbour Ships**: 41 procedural towers with lit window grids, drifting burst-lit clouds, pulsing beacons, and 3 slow-moving harbour ships with V-wakes and navigation lights.
- **Planar Water Reflections & Tapered Ribbon Trails**: Rippled water reflections of the skyline, ships, launch boats, and fireworks, paired with 7-frame `Vertices.raw` ribbon trails, expanding shockwaves, and flash-lit smoke puffs.
- **4 ACES Color Palettes**: *Champagne Gold*, *Midnight Sapphire*, *Crimson Silk*, and *Royal Emerald*.
- **Synthesized Audio**: In-memory WAV fuse sizzle, cracker pop, mortar launch thump/whoosh, speed-of-sound delayed boom, and crackle tail via `FireworksAudio`.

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
