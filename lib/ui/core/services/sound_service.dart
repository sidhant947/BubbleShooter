import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';

class SoundService {
  SoundService._();

  static const int _sampleRate = 22050;
  static const int _poolSize = 8;
  static bool enabled = true;

  static final List<AudioPlayer> _pool = [];
  static final Map<String, Source> _sources = {};
  static int _poolIndex = 0;
  static bool _contextConfigured = false;

  static Uint8List? _shootWav;
  static Uint8List? _bounceWav;
  static Uint8List? _popWav;
  static Uint8List? _dropWav;
  static Uint8List? _winWav;
  static Uint8List? _loseWav;

  static void playShoot() {
    _shootWav ??= _synthSweep(180, 420, 0.07, 0.35);
    _play('shoot', _shootWav!, volume: 0.45);
  }

  static void playBounce() {
    _bounceWav ??= _synthSweep(250, 120, 0.045, 0.3);
    _play('bounce', _bounceWav!, volume: 0.38);
  }

  static void playPop({int combo = 1}) {
    _popWav ??= _synthSweep(380, 760, 0.065, 0.45);
    final rate = (0.95 + (combo - 1) * 0.08).clamp(0.95, 1.75);
    _play('pop', _popWav!, volume: 0.55, rate: rate);
  }

  static void playDrop() {
    _dropWav ??= _synthChord([523.25, 659.25, 783.99], 0.18, 0.35);
    _play('drop', _dropWav!, volume: 0.48);
  }

  static void playWin() {
    _winWav ??= _synthNotes([523.25, 659.25, 783.99, 1046.5], 0.08, 0.4);
    _play('win', _winWav!, volume: 0.55);
  }

  static void playGameOver() {
    _loseWav ??= _synthSweep(330, 165, 0.28, 0.4);
    _play('lose', _loseWav!, volume: 0.5);
  }

  static Future<void> dispose() async {
    final players = List<AudioPlayer>.from(_pool);
    _pool.clear();
    _poolIndex = 0;
    for (final player in players) {
      try {
        await player.stop();
        await player.dispose();
      } catch (_) {}
    }
  }

  static Future<void> _ensureAudioContext() async {
    if (_contextConfigured) return;
    _contextConfigured = true;
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
    } catch (_) {}
  }

  static Future<Source> _getSource(String key, Uint8List wav) async {
    final existing = _sources[key];
    if (existing != null) return existing;
    try {
      final file = File('${Directory.systemTemp.path}/bs_sfx_$key.wav');
      if (!await file.exists()) {
        await file.writeAsBytes(wav, flush: true);
      }
      final source = DeviceFileSource(file.path);
      _sources[key] = source;
      return source;
    } catch (_) {
      final source = BytesSource(wav);
      _sources[key] = source;
      return source;
    }
  }

  static AudioPlayer _nextPlayer(PlayerMode mode) {
    if (_pool.length < _poolSize) {
      final player = AudioPlayer()
        ..setReleaseMode(ReleaseMode.stop)
        ..setPlayerMode(mode);
      _pool.add(player);
      return player;
    }
    final player = _pool[_poolIndex % _pool.length];
    _poolIndex = (_poolIndex + 1) % _pool.length;
    return player;
  }

  static Future<void> _play(
    String key,
    Uint8List wav, {
    double volume = 0.5,
    double rate = 1.0,
  }) async {
    if (!enabled) return;
    try {
      await _ensureAudioContext();
      final source = await _getSource(key, wav);
      final mode = source is DeviceFileSource
          ? PlayerMode.lowLatency
          : PlayerMode.mediaPlayer;
      final player = _nextPlayer(mode);
      await player.stop();
      await player.setVolume(volume);
      if (rate != 1.0) {
        await player.setPlaybackRate(rate);
      } else {
        await player.setPlaybackRate(1.0);
      }
      await player.play(source, mode: mode);
    } catch (_) {}
  }

  static Uint8List _synthSweep(
    double f0,
    double f1,
    double durationSec,
    double amp,
  ) {
    final count = (_sampleRate * durationSec).round();
    final samples = Int16List(count);
    double phase = 0;
    for (int i = 0; i < count; i++) {
      final t = i / count;
      final freq = f0 + (f1 - f0) * t;
      phase += 2 * math.pi * freq / _sampleRate;
      final env = math.sin(t * math.pi) * (1.0 - t * 0.4);
      samples[i] =
          (math.sin(phase) * amp * env * 32767).round().clamp(-32768, 32767);
    }
    return _encodeWav(samples);
  }

  static Uint8List _synthChord(
    List<double> freqs,
    double durationSec,
    double amp,
  ) {
    final count = (_sampleRate * durationSec).round();
    final samples = Int16List(count);
    for (int i = 0; i < count; i++) {
      final t = i / count;
      final env = (1.0 - t) * (1.0 - t);
      double sum = 0;
      for (final f in freqs) {
        sum += math.sin(2 * math.pi * f * (i / _sampleRate));
      }
      final val = (sum / freqs.length) * amp * env;
      samples[i] = (val * 32767).round().clamp(-32768, 32767);
    }
    return _encodeWav(samples);
  }

  static Uint8List _synthNotes(
    List<double> freqs,
    double noteSec,
    double amp,
  ) {
    final perNote = (_sampleRate * noteSec).round();
    final samples = Int16List(perNote * freqs.length);
    for (int n = 0; n < freqs.length; n++) {
      final f = freqs[n];
      for (int i = 0; i < perNote; i++) {
        final t = i / perNote;
        final env = math.sin(t * math.pi);
        final val = math.sin(2 * math.pi * f * (i / _sampleRate)) * amp * env;
        samples[n * perNote + i] =
            (val * 32767).round().clamp(-32768, 32767);
      }
    }
    return _encodeWav(samples);
  }

  static Uint8List _encodeWav(Int16List samples) {
    final dataBytes = samples.length * 2;
    final header = ByteData(44 + dataBytes);
    void writeAscii(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        header.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    header.setUint32(4, 36 + dataBytes, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, 1, Endian.little);
    header.setUint32(24, _sampleRate, Endian.little);
    header.setUint32(28, _sampleRate * 2, Endian.little);
    header.setUint16(32, 2, Endian.little);
    header.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    header.setUint32(40, dataBytes, Endian.little);

    for (int i = 0; i < samples.length; i++) {
      header.setInt16(44 + i * 2, samples[i], Endian.little);
    }
    return header.buffer.asUint8List();
  }
}
