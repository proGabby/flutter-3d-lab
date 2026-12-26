import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';

class FireworksAudio {
  bool soundEnabled = true;

  AudioPool? _fusePool;
  AudioPool? _crackerPool;
  AudioPool? _launchPool;
  AudioPool? _boomPool;
  AudioPool? _crackleTailPool;
  bool _initialized = false;
  final List<Timer> _timers = [];

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      _fusePool = await AudioPool.create(
        source: BytesSource(_buildFuseSizzleWav(), mimeType: 'audio/wav'),
        maxPlayers: 4,
      );
      _crackerPool = await AudioPool.create(
        source: BytesSource(_buildCrackerPopWav(), mimeType: 'audio/wav'),
        maxPlayers: 8,
      );
      _launchPool = await AudioPool.create(
        source: BytesSource(_buildLaunchWav(), mimeType: 'audio/wav'),
        maxPlayers: 6,
      );
      _boomPool = await AudioPool.create(
        source: BytesSource(_buildBoomWav(), mimeType: 'audio/wav'),
        maxPlayers: 6,
      );
      _crackleTailPool = await AudioPool.create(
        source: BytesSource(_buildCrackleTailWav(), mimeType: 'audio/wav'),
        maxPlayers: 4,
      );
    } catch (_) {
      // Optional in headless/test environments.
    }
  }

  void playFuseSizzle({double volume = 0.25, double pan = 0.0}) {
    if (!soundEnabled || _fusePool == null) return;
    _fusePool!.start(volume: volume.clamp(0.0, 1.0));
  }

  void playCrackerPop({double intensity = 1.0, double pan = 0.0}) {
    if (!soundEnabled || _crackerPool == null) return;
    _crackerPool!.start(volume: (0.48 * intensity).clamp(0.0, 1.0));
  }

  void playLaunchSound({double power = 1.0, double pan = 0.0}) {
    if (!soundEnabled || _launchPool == null) return;
    _launchPool!.start(volume: (0.34 * power).clamp(0.0, 1.0));
  }

  void playBoomSound({double power = 1.0, bool crackle = false, int delayMs = 140}) {
    if (!soundEnabled) return;
    _timers.add(
      Timer(Duration(milliseconds: delayMs), () {
        _boomPool?.start(volume: (0.68 * power).clamp(0.0, 1.0));
      }),
    );
    if (crackle) {
      _timers.add(
        Timer(Duration(milliseconds: delayMs + 220), () {
          _crackleTailPool?.start(volume: (0.40 * power).clamp(0.0, 1.0));
        }),
      );
    }
  }

  Uint8List _encodeWav(Float64List samples, int sampleRate) {
    final numSamples = samples.length;
    final dataSize = numSamples * 2;
    final bytes = BytesBuilder();

    void writeStr(String s) => bytes.add(s.codeUnits);
    void writeU32(int v) => bytes.add([
          v & 0xFF,
          (v >> 8) & 0xFF,
          (v >> 16) & 0xFF,
          (v >> 24) & 0xFF,
        ]);
    void writeU16(int v) => bytes.add([v & 0xFF, (v >> 8) & 0xFF]);

    writeStr('RIFF');
    writeU32(36 + dataSize);
    writeStr('WAVE');
    writeStr('fmt ');
    writeU32(16);
    writeU16(1);
    writeU16(1);
    writeU32(sampleRate);
    writeU32(sampleRate * 2);
    writeU16(2);
    writeU16(16);
    writeStr('data');
    writeU32(dataSize);

    final pcm = ByteData(dataSize);
    for (int i = 0; i < numSamples; i++) {
      final s = (samples[i].clamp(-1.0, 1.0) * 32767.0).round();
      pcm.setInt16(i * 2, s, Endian.little);
    }
    bytes.add(pcm.buffer.asUint8List());
    return bytes.toBytes();
  }

  Uint8List _buildFuseSizzleWav() {
    const sr = 22050;
    const dur = 0.42;
    final n = (sr * dur).round();
    final samples = Float64List(n);
    final rng = math.Random(11);
    double lp = 0.0, hp = 0.0, prev = 0.0;
    for (int i = 0; i < n; i++) {
      final t = i / sr;
      final env = math.sin(math.min(1.0, t / 0.03) * math.pi * 0.5) * math.exp(-t * 3.5);
      final noise = rng.nextDouble() * 2.0 - 1.0;
      lp += (noise - lp) * (0.28 + 0.22 * (t / dur));
      hp = 0.88 * (hp + lp - prev);
      prev = lp;
      samples[i] = hp * env * 0.65;
    }
    return _encodeWav(samples, sr);
  }

  Uint8List _buildCrackerPopWav() {
    const sr = 22050;
    const dur = 0.11;
    final n = (sr * dur).round();
    final samples = Float64List(n);
    final rng = math.Random(22);
    double phase = 0.0;
    for (int i = 0; i < n; i++) {
      final t = i / sr;
      final freq = 48.0 + 240.0 * math.exp(-t * 45.0);
      phase += 2.0 * math.pi * freq / sr;
      final punch = math.sin(phase) * math.exp(-t * 38.0) * 0.45;
      final snap = (rng.nextDouble() * 2.0 - 1.0) * math.exp(-t * 28.0) * 0.72;
      samples[i] = (punch + snap) * math.min(1.0, t / 0.002);
    }
    return _encodeWav(samples, sr);
  }

  Uint8List _buildLaunchWav() {
    const sr = 22050;
    const dur = 0.58;
    final n = (sr * dur).round();
    final samples = Float64List(n);
    final rng = math.Random(33);
    double lp = 0.0, bp = 0.0, phase = 0.0;
    for (int i = 0; i < n; i++) {
      final t = i / sr;
      final thumpFreq = 34.0 + 98.0 * math.exp(-t * 14.0);
      phase += 2.0 * math.pi * thumpFreq / sr;
      final thump = math.sin(phase) * math.exp(-t * 12.0) * 0.65;
      final noise = rng.nextDouble() * 2.0 - 1.0;
      lp += (noise - lp) * (0.08 + 0.25 * (t / dur));
      bp += (lp - bp) * 0.18;
      final whoosh = (lp - bp * 0.55) * math.sin(math.min(1.0, t / 0.06) * math.pi * 0.5) * math.exp(-t * 4.2);
      samples[i] = thump + whoosh * 0.55;
    }
    return _encodeWav(samples, sr);
  }

  Uint8List _buildBoomWav() {
    const sr = 22050;
    const dur = 1.48;
    final n = (sr * dur).round();
    final samples = Float64List(n);
    final rng = math.Random(44);
    double lp = 0.0, phase = 0.0;
    for (int i = 0; i < n; i++) {
      final t = i / sr;
      final freq = 22.0 + 72.0 * math.exp(-t * 12.0);
      phase += 2.0 * math.pi * freq / sr;
      final sub = math.sin(phase) * math.exp(-t * 4.6) * 0.72;
      final noise = rng.nextDouble() * 2.0 - 1.0;
      lp += (noise - lp) * (0.04 + 0.16 * math.exp(-t * 5.5));
      final rumble = lp * math.exp(-t * 2.2) * 0.85;
      samples[i] = (sub + rumble) * math.min(1.0, t / 0.01);
    }
    return _encodeWav(samples, sr);
  }

  Uint8List _buildCrackleTailWav() {
    const sr = 22050;
    const dur = 0.95;
    final n = (sr * dur).round();
    final samples = Float64List(n);
    final rng = math.Random(55);
    for (int p = 0; p < 16; p++) {
      final start = (rng.nextDouble() * 0.75 * sr).round();
      final popLen = (0.022 * sr).round();
      final amp = 0.32 + rng.nextDouble() * 0.5;
      for (int k = 0; k < popLen && start + k < n; k++) {
        samples[start + k] += (rng.nextDouble() * 2.0 - 1.0) * math.exp(-(k / popLen) * 6.0) * amp;
      }
    }
    for (int i = 0; i < n; i++) {
      final x = samples[i] * 0.9;
      samples[i] = x / (1.0 + x.abs());
    }
    return _encodeWav(samples, sr);
  }

  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    _fusePool?.dispose();
    _crackerPool?.dispose();
    _launchPool?.dispose();
    _boomPool?.dispose();
    _crackleTailPool?.dispose();
  }
}
