# Flutter 3D Simulations

A collection of interactive 3D simulations built in pure Flutter using custom 3D projection, depth-sorted `CustomPainter` rendering, procedural sprites, spring/particle physics, and synthesized audio.

Each simulation lives in its own standalone Flutter project directory.

## Simulations

| Project | Description | Link |
| --- | --- | --- |
| `christmas_tree_animation_flutter` | **NOËL** — Interactive 3D Christmas tree with orbit/zoom controls, raycasted ornaments/gifts/star, ACES color palettes, fairy-light modes, snow/breeze physics, and synthesized WAV chimes. | [View README](christmas_tree_animation_flutter/README.md) |
| `new_year_fireworks_flutter` | **NEW YEAR** — Interactive 3D fireworks over a waterfront city skyline with tap-to-launch raycasting, water reflections, smoke trails, 4 shell types, and synthesized boom/crackle audio. | [View README](new_year_fireworks_flutter/README.md) |

## Shared Technical Approach

- **Custom 3D Math & Projection**: `Mat4`, `Vec3`, perspective projection, and inverse view-projection raycasting without external 3D engines.
- **High-Throughput `CustomPainter` Rendering**: Depth-sorted `Vertices.raw` triangles, `drawAtlas` sprite batching, and `BlendMode.plus` additive lighting.
- **ACES Tone-Mapped Palettes**: Smooth color crossfading and studio-lit shading.
- **Procedural Assets & Audio**: Runtime-generated `ui.Image` sprite atlases and in-memory synthesized WAV sound effects.
- **Frosted-Glass HUD**: Minimal, responsive floating controls.

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) installed and available on your `PATH`

### Clone & Run a Simulation

```bash
git clone https://github.com/proGabby/flutter-3d-lab.git
cd flutter_3d_simulations/<project-directory>
flutter pub get
flutter run
```

For example, to run the Christmas tree simulation:

```bash
cd flutter_3d_simulations/christmas_tree_animation_flutter
flutter pub get
flutter run
```

To run static analysis and tests inside any project:

```bash
flutter analyze
flutter test
```
