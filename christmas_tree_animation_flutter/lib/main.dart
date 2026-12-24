import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'chime_audio.dart';
import 'sprite_atlas.dart';
import 'tree_painter.dart';
import 'tree_scene.dart';
import 'ui/tree_hud.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NoelApp());
}

class NoelApp extends StatelessWidget {
  const NoelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NOËL — Interactive 3D Christmas Tree',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF06090D),
      ),
      home: const ChristmasTreeScreen(),
    );
  }
}

class ChristmasTreeScreen extends StatefulWidget {
  const ChristmasTreeScreen({super.key});

  @override
  State<ChristmasTreeScreen> createState() => _ChristmasTreeScreenState();
}

class _ChristmasTreeScreenState extends State<ChristmasTreeScreen>
    with SingleTickerProviderStateMixin {
  late final ChimeAudio _audio;
  late final TreeScene _scene;
  SpriteAtlas? _atlas;
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  int _frameTick = 0;

  // Pointer & gesture tracking
  final Map<int, Offset> _pointers = {};
  Offset _downPos = Offset.zero;
  DateTime _downTime = DateTime.now();
  bool _dragged = false;
  double _pinchStartDist = 0.0;
  double _pinchStartCamDist = 7.85;
  bool _hoveringInteractive = false;

  @override
  void initState() {
    super.initState();
    _audio = ChimeAudio();
    _audio.init();
    _scene = TreeScene(_audio)
      ..onHintDismissed = () {
        if (mounted) setState(() {});
      };

    SpriteAtlas.generate().then((atlas) {
      if (mounted) {
        setState(() => _atlas = atlas);
      } else {
        atlas.dispose();
      }
    });

    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastElapsed = elapsed;
    _scene.update(dt, _pointers.isNotEmpty);
    if (mounted) {
      setState(() => _frameTick++);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _scene.dispose();
    _audio.dispose();
    _atlas?.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent e) {
    _pointers[e.pointer] = e.localPosition;
    if (_pointers.length == 1) {
      _downPos = e.localPosition;
      _downTime = DateTime.now();
      _dragged = false;
    } else if (_pointers.length == 2) {
      final pts = _pointers.values.toList();
      _pinchStartDist = (pts[1] - pts[0]).distance;
      _pinchStartCamDist = _scene.targetDist;
      _dragged = true;
    }
  }

  void _onPointerMove(PointerMoveEvent e) {
    final prev = _pointers[e.pointer];
    if (prev == null) return;
    final dx = e.localPosition.dx - prev.dx;
    final dy = e.localPosition.dy - prev.dy;
    _pointers[e.pointer] = e.localPosition;

    if (_pointers.length == 1) {
      if ((e.localPosition - _downPos).distance > 7.0) {
        _dragged = true;
      }
      if (_dragged) {
        _scene.targetYaw -= dx * 0.0072;
        _scene.targetPitch = (_scene.targetPitch + dy * 0.0055).clamp(
          -0.18,
          0.72,
        );
      }
    } else if (_pointers.length == 2) {
      final pts = _pointers.values.toList();
      final dist = (pts[1] - pts[0]).distance;
      if (_pinchStartDist > 10.0) {
        _scene.targetDist = (_pinchStartCamDist * (_pinchStartDist / dist))
            .clamp(3.2, 9.5);
      }
    }
  }

  void _onPointerUp(PointerUpEvent e, Size size) {
    final wasSingle = _pointers.length == 1;
    _pointers.remove(e.pointer);
    if (wasSingle &&
        !_dragged &&
        DateTime.now().difference(_downTime).inMilliseconds < 420) {
      _scene.handleTap(
        e.localPosition.dx,
        e.localPosition.dy,
        size.width,
        size.height,
        isTouch: e.kind == PointerDeviceKind.touch,
      );
    }
  }

  void _onPointerCancel(PointerCancelEvent e) {
    _pointers.remove(e.pointer);
  }

  void _onPointerHover(PointerHoverEvent e, Size size) {
    final hit = _scene.pickScene(
      e.localPosition.dx,
      e.localPosition.dy,
      size.width,
      size.height,
      generous: 1.0,
    );
    _scene.hoveredOrnament = (hit != null && hit.type == 'ornament')
        ? hit.index
        : -1;
    _scene.hoveredStar = hit != null && hit.type == 'star';
    final interactive =
        _scene.hoveredOrnament >= 0 ||
        _scene.hoveredStar ||
        (hit != null && hit.type == 'gift');
    if (interactive != _hoveringInteractive) {
      setState(() => _hoveringInteractive = interactive);
    }
  }

  void _onPointerSignal(PointerSignalEvent e) {
    if (e is PointerScrollEvent) {
      _scene.targetDist = (_scene.targetDist + e.scrollDelta.dy * 0.0032).clamp(
        3.2,
        9.5,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      backgroundColor: const Color(0xFF06090D),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return Stack(
            fit: StackFit.expand,
            children: [
              // 3D Interactive Canvas
              MouseRegion(
                cursor: _hoveringInteractive
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.grab,
                onHover: (e) => _onPointerHover(e, size),
                child: Listener(
                  onPointerDown: _onPointerDown,
                  onPointerMove: _onPointerMove,
                  onPointerUp: (e) => _onPointerUp(e, size),
                  onPointerCancel: _onPointerCancel,
                  onPointerSignal: _onPointerSignal,
                  behavior: HitTestBehavior.opaque,
                  child: _atlas == null
                      ? const SizedBox.expand()
                      : CustomPaint(
                          painter: TreePainter(scene: _scene, atlas: _atlas!),
                          isComplex: true,
                          willChange: true,
                          child: ValueListenableBuilder<int>(
                            valueListenable: ValueNotifier<int>(_frameTick),
                            builder: (_, _, _) => const SizedBox.expand(),
                          ),
                        ),
                ),
              ),

              TreeTopHud(
                isCompact: isCompact,
                soundEnabled: _audio.soundEnabled,
                autoOrbit: _scene.autoOrbit,
                onToggleSound: () {
                  setState(() {
                    _audio.soundEnabled = !_audio.soundEnabled;
                    if (_audio.soundEnabled)
                      _audio.playChime(7, gainScale: 0.65);
                  });
                },
                onToggleAutoOrbit: () =>
                    setState(() => _scene.autoOrbit = !_scene.autoOrbit),
                onResetView: () => setState(() => _scene.resetView()),
              ),

              TreeHintBanner(
                isCompact: isCompact,
                dismissed: _scene.hintDismissed,
              ),

              TreeControlDock(
                isCompact: isCompact,
                activePaletteIdx: _scene.targetPaletteIdx,
                lightMode: _scene.lightMode,
                snowEnabled: _scene.snowEnabled,
                breezeEnabled: _scene.breezeEnabled,
                onSelectPalette: (idx) =>
                    setState(() => _scene.selectPalette(idx)),
                onSelectLightMode: (mode) =>
                    setState(() => _scene.lightMode = mode),
                onToggleSnow: () =>
                    setState(() => _scene.snowEnabled = !_scene.snowEnabled),
                onToggleBreeze: () => setState(
                  () => _scene.breezeEnabled = !_scene.breezeEnabled,
                ),
                onTriggerSparkle: () =>
                    setState(() => _scene.triggerGrandCascade()),
              ),
            ],
          );
        },
      ),
    );
  }
}
