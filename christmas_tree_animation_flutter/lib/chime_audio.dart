import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

class ChimeAudio {
  static const List<double> chimeScale = [
    523.25,
    587.33,
    659.25,
    739.99,
    783.99,
    880.00,
    987.77,
    1046.50,
    1174.66,
    1318.51,
    1479.98,
    1567.98,
    1760.00,
  ];

  bool soundEnabled = true;
  final List<Uint8List> _noteWavs = [];
  final List<AudioPlayer> _pool = [];
  final List<Timer> _pendingTimers = [];
  int _poolCursor = 0;
  bool _initialized = false;
  bool _disposed = false;

  Future<void> init() async {
    if (_initialized || _disposed) return;
    _initialized = true;

    for (final freq in chimeScale) {
      _noteWavs.add(_synthesizeChimeWav(freq));
    }

    for (int i = 0; i < 8; i++) {
      if (_disposed) return;
      try {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        if (_disposed) {
          p.dispose();
          return;
        }
        _pool.add(p);
      } catch (_) {
        // Platform audio channel unavailable (e.g., headless unit tests)
        break;
      }
    }
  }

  Uint8List _synthesizeChimeWav(double freq) {
    const int sampleRate = 22050;
    const double durationSec = 1.60;
    final int numSamples = (sampleRate * durationSec).round();
    final int dataBytes = numSamples * 2;
    final byteData = ByteData(44 + dataBytes);

    // RIFF WAV header
    void writeAscii(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        byteData.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    byteData.setUint32(4, 36 + dataBytes, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    byteData.setUint32(16, 16, Endian.little); // PCM
    byteData.setUint16(20, 1, Endian.little);
    byteData.setUint16(22, 1, Endian.little); // Mono
    byteData.setUint32(24, sampleRate, Endian.little);
    byteData.setUint32(28, sampleRate * 2, Endian.little);
    byteData.setUint16(32, 2, Endian.little);
    byteData.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    byteData.setUint32(40, dataBytes, Endian.little);

    // 4 partials matching the Web Audio synthesizer in index.html
    const partials = [
      (mult: 1.0, amp: 0.42, decay: 1.55),
      (mult: 2.0, amp: 0.16, decay: 0.95),
      (mult: 2.756, amp: 0.12, decay: 0.72),
      (mult: 5.04, amp: 0.06, decay: 0.34),
    ];

    for (int i = 0; i < numSamples; i++) {
      final t = i / sampleRate;
      final attack = (t / 0.008).clamp(0.0, 1.0);
      double sample = 0.0;
      for (final p in partials) {
        final env = math.exp(
          -9.21 * t / p.decay,
        ); // exp(-ln(10000) * t / decay)
        sample += math.sin(2.0 * math.pi * freq * p.mult * t) * p.amp * env;
      }
      sample *= attack * 0.45;
      final s16 = (sample.clamp(-1.0, 1.0) * 32767.0).round();
      byteData.setInt16(44 + i * 2, s16, Endian.little);
    }

    return byteData.buffer.asUint8List();
  }

  void playChime(int noteIndex, {double gainScale = 1.0, int delayMs = 0}) {
    if (_disposed ||
        !soundEnabled ||
        !_initialized ||
        _noteWavs.isEmpty ||
        _pool.isEmpty)
      return;
    if (delayMs > 0) {
      late final Timer timer;
      timer = Timer(Duration(milliseconds: delayMs), () {
        _pendingTimers.remove(timer);
        if (!_disposed && soundEnabled) {
          _playImmediate(noteIndex, gainScale);
        }
      });
      _pendingTimers.add(timer);
      return;
    }
    _playImmediate(noteIndex, gainScale);
  }

  Future<void> _playImmediate(int noteIndex, double gainScale) async {
    if (_disposed || _pool.isEmpty || _noteWavs.isEmpty) return;
    final idx = noteIndex.clamp(0, _noteWavs.length - 1);
    final player = _pool[_poolCursor % _pool.length];
    _poolCursor = (_poolCursor + 1) % _pool.length;

    try {
      await player.stop();
      await player.setVolume((0.55 * gainScale).clamp(0.05, 1.0));
      await player.play(BytesSource(_noteWavs[idx], mimeType: 'audio/wav'));
    } catch (_) {
      // Ignore audio errors on platforms without audio output
    }
  }

  void playCascadeArpeggio() {
    if (!soundEnabled) return;
    const notes = [12, 10, 9, 7, 6, 4, 2, 0, 4, 7, 11];
    for (int i = 0; i < notes.length; i++) {
      playChime(notes[i], gainScale: 0.55, delayMs: i * 75);
    }
  }

  void dispose() {
    _disposed = true;
    for (final t in _pendingTimers) {
      t.cancel();
    }
    _pendingTimers.clear();
    for (final p in _pool) {
      p.dispose();
    }
    _pool.clear();
  }
}
