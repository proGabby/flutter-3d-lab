# NOËL — Interactive 3D Christmas Tree (Flutter)

An interactive 3D Christmas tree simulation built in pure Flutter using custom 3D projection, depth-sorted `CustomPainter` rendering (`Vertices.raw`, `drawAtlas`, and `BlendMode.plus`), procedural sprite atlases, spring/particle physics, 3D raycasting, and synthesized chime audio.

## Preview

<p align="center">
  <img src="docs/screenshot.jpg" alt="NOËL — Interactive 3D Christmas Tree Screenshot" width="320" />
</p>

<p align="center">
  <video src="docs/demo.mp4" controls width="320">
    <a href="docs/demo.mp4">Watch screen recording (MP4)</a>
  </video>
</p>

> If your Markdown viewer doesn't render inline `<video>`, open [docs/demo.mp4](docs/demo.mp4) directly.

## Features

- **Interactive 3D Camera**: Drag to orbit, pinch or scroll to zoom, toggle auto-rotation, and reset the camera view.
- **3D Raycasting & Physics**:
  - Tap **ornaments** for pendulum swing physics, sympathetic shimmer on nearby ornaments, sparkle bursts, and tuned chime notes.
  - Tap the **star topper** (or **Sparkle** button) to trigger a top-down grand cascade wave and arpeggio.
  - Tap **gift boxes** under the tree for bounce physics and chimes.
  - Tap **foliage** for localized impulse ripples and sparkle bursts.
- **Color Palettes**: Smooth ACES tone-mapped transitions between *Warm Champagne*, *Nordic Crimson & Gold*, *Winter Frost & Silver*, and *Emerald Aurora*.
- **Light Modes & Atmosphere**: Switch between *Twinkle*, *Cascade*, *Breathe*, and *Spiral* fairy-light animations, plus toggleable *Snow* and *Breeze* simulation.
- **Synthesized Audio**: In-memory WAV chimes and cascade arpeggios via `ChimeAudio`.

## Architecture

```text
lib/
├── main.dart                         # App entry, ticker loop, gesture handling, screen composition
├── math3d.dart                       # 3D projection, Mat4, Vec3, Mulberry32 PRNG
├── palettes.dart                     # ACES tone-mapped color palettes and smooth crossfading
├── sprite_atlas.dart                 # Procedurally generated ui.Image sprites (fronds, glow, sparkle, snow)
├── chime_audio.dart                  # In-memory synthesized WAV chime & arpeggio playback
├── tree_scene.dart                   # Scene state, physics simulation, wind, and interaction triggers
├── tree_painter.dart                 # CustomPainter camera setup, depth sorting, and render orchestration
├── scene/
│   ├── scene_models.dart             # SolidTri, GiftBox, SprigInstance, FairyBulb, Ornament, particles, PickHit
│   ├── solid_mesh_builder.dart       # Procedural triangle/quad/cylinder/box mesh builder
│   ├── tree_geometry_builder.dart    # Planter, trunk, gifts, star, foliage, garland, ornaments, and snow
│   └── scene_raycaster.dart          # Ray-sphere and foliage-cone hit testing
├── painting/
│   ├── paint_math.dart               # Projection typedef, depth-sort structs, and Vertices.raw batch helper
│   ├── atmosphere_painter.dart       # Sky gradient, studio halo, bokeh, floor light pool, and vignette
│   ├── solid_mesh_painter.dart       # Solid mesh lighting/shading for planter, trunk, gifts, and star
│   ├── foliage_painter.dart          # Garland wire, batched frond quads, and ornament shading
│   └── particle_painter.dart         # Additive drawAtlas passes for fairy lights, sparkles, and snow
└── ui/
    ├── glass_controls.dart           # Frosted-glass icon buttons, swatches, mode pills, and sparkle CTA
    └── tree_hud.dart                 # Top HUD bar, animated hint banner, and bottom control dock
```

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) installed and available on your `PATH`

### Clone & Run

```bash
git clone https://github.com/proGabby/flutter-3d-lab.git
cd flutter_3d_simulations/christmas_tree_animation_flutter
flutter pub get
flutter run
```

To target a specific device (e.g., macOS, iOS, Android, Chrome):

```bash
flutter devices
flutter run -d <device-id>
```

### Using the Simulation

- **Orbit / Zoom**: Drag anywhere to orbit around the tree; pinch or scroll to zoom.
- **Interact**: Tap or click ornaments, gift boxes, foliage, or the star topper to trigger physics, sparkle bursts, and chime notes.
- **Top HUD**: Toggle chime audio, toggle auto-rotation, or reset the camera view.
- **Bottom Dock**: Switch color palettes, change fairy-light modes (*Twinkle*, *Cascade*, *Breathe*, *Spiral*), toggle *Snow* and *Breeze*, or press **Sparkle** for a grand cascade.

### Analysis & Tests

```bash
flutter analyze
flutter test
```
