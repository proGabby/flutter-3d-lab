import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'fireworks_audio.dart';
import 'fireworks_painter.dart';
import 'scene/fireworks_models.dart';
import 'scene/fireworks_scene.dart';
import 'sprite_atlas.dart';
import 'ui/fireworks_hud.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NewYearFireworksApp());
}

class NewYearFireworksApp extends StatelessWidget {
  const NewYearFireworksApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '2027 · LUMIÈRE — Interactive 3D New Year Fireworks',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF04060C),
      ),
      home: const FireworksScreen(),
    );
  }
}

class FireworksScreen extends StatefulWidget {
  const FireworksScreen({super.key});

  @override
  State<FireworksScreen> createState() => _FireworksScreenState();
}

class _FireworksScreenState extends State<FireworksScreen> with SingleTickerProviderStateMixin {
  late final FireworksAudio _audio;
  late final FireworksScene _scene;
  SpriteAtlas? _atlas;
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  int _frameTick = 0;

  final Map<int, Offset> _pointers = {};
  Offset _downPos = Offset.zero;
  DateTime _downTime = DateTime.now();
  bool _dragged = false;
  bool _isRightDrag = false;
  double _pinchStartDist = 0.0;
  double _pinchStartCamDist = 23.0;
  Offset _pinchPrevMid = Offset.zero;
  DateTime _swipeCrackerTime = DateTime.fromMillisecondsSinceEpoch(0);
  bool _hoveringBarge = false;
  Size _viewSize = const Size(800, 600);

  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _audio = FireworksAudio();
    _audio.init();
    _scene = FireworksScene(_audio)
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
    _scene.update(dt, _pointers.isNotEmpty, _viewSize.width, _viewSize.height);
    if (mounted) {
      setState(() => _frameTick++);
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _ticker.dispose();
    _scene.dispose();
    _audio.dispose();
    _atlas?.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent e, Size size) {
    _pointers[e.pointer] = e.localPosition;
    if (_pointers.length == 1) {
      _downPos = e.localPosition;
      _downTime = DateTime.now();
      _dragged = false;
      _isRightDrag = (e.buttons & kSecondaryMouseButton) != 0;

      if (_scene.interactMode == InteractMode.fire && !_isRightDrag) {
        final hitR = e.kind == PointerDeviceKind.touch ? 2.1 : 1.45;
        final bIdx = _scene.pickBarge(e.localPosition.dx, e.localPosition.dy, size.width, size.height, hitRadius: hitR);
        if (bIdx >= 0) {
          HapticFeedback.mediumImpact();
          _scene.launchFromPad(bIdx);
          _scene.cancelCharge();
        } else {
          _scene.beginCharge(e.localPosition.dx, e.localPosition.dy);
        }
      }
    } else if (_pointers.length == 2) {
      _scene.cancelCharge();
      final pts = _pointers.values.toList();
      _pinchStartDist = (pts[1] - pts[0]).distance;
      _pinchStartCamDist = _scene.targetDist;
      _pinchPrevMid = (pts[0] + pts[1]) * 0.5;
      _dragged = true;
    }
  }

  void _onPointerMove(PointerMoveEvent e, Size size) {
    final prev = _pointers[e.pointer];
    if (prev == null) return;
    final dx = e.localPosition.dx - prev.dx;
    final dy = e.localPosition.dy - prev.dy;
    _pointers[e.pointer] = e.localPosition;

    if (_pointers.length == 1) {
      if ((e.localPosition - _downPos).distance > 14.0) {
        _dragged = true;
        if (_scene.chargeActive) _scene.cancelCharge();
      }
      if (_dragged) {
        if (_scene.interactMode == InteractMode.orbit || _isRightDrag) {
          _scene.targetYaw = (_scene.targetYaw - dx * 0.0055).clamp(-0.92, 0.92);
          _scene.targetPitch = (_scene.targetPitch + dy * 0.0045).clamp(-0.14, 0.42);
        } else {
          final now = DateTime.now();
          if (now.difference(_swipeCrackerTime).inMilliseconds > 72) {
            _swipeCrackerTime = now;
            final p = _scene.skyPointFromPointer(
              e.localPosition.dx,
              e.localPosition.dy,
              size.width,
              size.height,
              clampMinY: 2.2,
            );
            _scene.spawnSingleCrackerPop(p.x, p.y, p.z, intensity: 0.92);
            _scene.dismissHint();
          }
        }
      }
    } else if (_pointers.length == 2) {
      final pts = _pointers.values.toList();
      final dist = (pts[1] - pts[0]).distance;
      if (_pinchStartDist > 10.0) {
        _scene.targetDist = (_pinchStartCamDist * (_pinchStartDist / dist)).clamp(14.5, 38.0);
      }
      final mid = (pts[0] + pts[1]) * 0.5;
      _scene.targetYaw = (_scene.targetYaw - (mid.dx - _pinchPrevMid.dx) * 0.005).clamp(-0.92, 0.92);
      _scene.targetPitch = (_scene.targetPitch + (mid.dy - _pinchPrevMid.dy) * 0.004).clamp(-0.16, 0.42);
      _pinchPrevMid = mid;
    }
  }

  void _onPointerUp(PointerUpEvent e, Size size) {
    final wasSingle = _pointers.length == 1;
    _pointers.remove(e.pointer);
    final heldMs = DateTime.now().difference(_downTime).inMilliseconds;
    if (wasSingle && !_dragged && !_isRightDrag) {
      final bIdx = _scene.pickBarge(e.localPosition.dx, e.localPosition.dy, size.width, size.height);
      if (bIdx >= 0 && _scene.interactMode == InteractMode.orbit) {
        _scene.launchFromPad(bIdx);
        _scene.cancelCharge();
        return;
      }
      if (bIdx < 0) {
        _scene.releaseSkyTapOrCharge(
          e.localPosition.dx,
          e.localPosition.dy,
          size.width,
          size.height,
          heldMs,
        );
        return;
      }
    }
    _scene.cancelCharge();
  }

  void _onPointerCancel(PointerCancelEvent e) {
    _pointers.remove(e.pointer);
    _scene.cancelCharge();
  }

  void _onPointerHover(PointerHoverEvent e, Size size) {
    if (_scene.interactMode != InteractMode.fire) {
      if (_hoveringBarge) setState(() => _hoveringBarge = false);
      return;
    }
    final hover = _scene.pickBarge(e.localPosition.dx, e.localPosition.dy, size.width, size.height) >= 0;
    if (hover != _hoveringBarge) {
      setState(() => _hoveringBarge = hover);
    }
  }

  void _onPointerSignal(PointerSignalEvent e) {
    if (e is PointerScrollEvent) {
      _scene.targetDist = (_scene.targetDist + e.scrollDelta.dy * 0.012).clamp(14.5, 34.0);
    }
  }

  KeyEventResult _onKeyEvent(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.digit1) {
      _scene.launchFromPad(0);
    } else if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.space) {
      _scene.launchFromPad(1);
    } else if (key == LogicalKeyboardKey.digit3) {
      _scene.launchFromPad(2);
    } else if (key == LogicalKeyboardKey.digit4) {
      _scene.launchFromPad(3);
    } else if (key == LogicalKeyboardKey.digit5) {
      _scene.launchFromPad(4);
    } else if (key == LogicalKeyboardKey.keyF) {
      _scene.triggerGrandFinale();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isCompact = screenSize.width < 680;
    final isExtraCompact = screenSize.width <= 410;
    final isLandscapeCompact = screenSize.height <= 500 && screenSize.width > screenSize.height;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: Scaffold(
        backgroundColor: const Color(0xFF04060C),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            _viewSize = size;
            return Stack(
              fit: StackFit.expand,
              children: [
                MouseRegion(
                  cursor: _hoveringBarge
                      ? SystemMouseCursors.click
                      : (_scene.interactMode == InteractMode.orbit
                          ? SystemMouseCursors.grab
                          : SystemMouseCursors.precise),
                  onHover: (e) => _onPointerHover(e, size),
                  child: Listener(
                    onPointerDown: (e) => _onPointerDown(e, size),
                    onPointerMove: (e) => _onPointerMove(e, size),
                    onPointerUp: (e) => _onPointerUp(e, size),
                    onPointerCancel: _onPointerCancel,
                    onPointerSignal: _onPointerSignal,
                    behavior: HitTestBehavior.opaque,
                    child: _atlas == null
                        ? const SizedBox.expand()
                        : CustomPaint(
                            painter: FireworksPainter(scene: _scene, atlas: _atlas!),
                            isComplex: true,
                            willChange: true,
                            child: ValueListenableBuilder<int>(
                              valueListenable: ValueNotifier<int>(_frameTick),
                              builder: (_, _, _) => const SizedBox.expand(),
                            ),
                          ),
                  ),
                ),

                ChargeReticle(
                  visible: _scene.chargeActive && _scene.chargeLevel > 0.01,
                  x: _scene.chargeX,
                  y: isCompact ? (_scene.chargeY - 26).clamp(60.0, size.height - 140) : _scene.chargeY,
                  level: _scene.chargeLevel,
                ),

                FireworksTopHud(
                  isCompact: isCompact,
                  isExtraCompact: isExtraCompact,
                  isLandscapeCompact: isLandscapeCompact,
                  soundEnabled: _audio.soundEnabled,
                  autoOrbit: _scene.autoOrbit,
                  onToggleSound: () {
                    setState(() {
                      _audio.soundEnabled = !_audio.soundEnabled;
                      if (_audio.soundEnabled) _audio.playFuseSizzle(volume: 0.25);
                    });
                  },
                  onToggleAutoOrbit: () => setState(() => _scene.autoOrbit = !_scene.autoOrbit),
                  onResetView: () => setState(() => _scene.resetView()),
                ),

                if (!isLandscapeCompact)
                  FireworksHintBanner(
                    isCompact: isCompact,
                    dismissed: _scene.hintDismissed,
                  ),

                FireworksConsole(
                  isCompact: isCompact,
                  isExtraCompact: isExtraCompact,
                  isLandscapeCompact: isLandscapeCompact,
                  barges: _scene.barges,
                  interactMode: _scene.interactMode,
                  activePaletteIdx: _scene.targetPaletteIdx,
                  autoShow: _scene.autoShow,
                  onLaunchPad: (idx) {
                    HapticFeedback.lightImpact();
                    setState(() => _scene.launchFromPad(idx));
                  },
                  onSelectInteractMode: (mode) => setState(() {
                    _scene.interactMode = mode;
                    _hoveringBarge = false;
                  }),
                  onSelectPalette: (idx) {
                    HapticFeedback.selectionClick();
                    setState(() => _scene.selectPalette(idx));
                  },
                  onToggleAutoShow: () => setState(() => _scene.autoShow = !_scene.autoShow),
                  onTriggerFinale: () {
                    HapticFeedback.heavyImpact();
                    setState(() => _scene.triggerGrandFinale());
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
