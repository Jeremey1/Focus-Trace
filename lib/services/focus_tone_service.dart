import 'dart:typed_data';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FocusToneService extends ChangeNotifier {
  FocusToneService() {
    _loadPreferences();
  }

  AudioPlayer? _player;

  bool _initialized = false;
  bool _isPlaying = false;
  bool _available = true;
  double _volume = 0.28;
  bool _dndOverrideEnabled = false;
  String? _lastError;

  bool get isPlaying => _isPlaying;
  double get volume => _volume;
  bool get available => _available;
  bool get dndOverrideEnabled => _dndOverrideEnabled;
  String? get lastError => _lastError;

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _dndOverrideEnabled = prefs.getBool('dnd_override_enabled') ?? false;
      notifyListeners();
    } catch (e) {
      debugPrint('FocusToneService prefs load failed: $e');
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    if (!_available) return;

    try {
      _player = AudioPlayer(playerId: 'focus_40hz_left');

      await _player!.setReleaseMode(ReleaseMode.loop);
      await _player!.setPlayerMode(PlayerMode.mediaPlayer);

      try {
        await _player!.setAudioContext(
          AudioContext(
            iOS: AudioContextIOS(
              category: AVAudioSessionCategory.playback,
              options: const {AVAudioSessionOptions.mixWithOthers},
            ),
            android: AudioContextAndroid(
              isSpeakerphoneOn: false,
              stayAwake: false,
              contentType: AndroidContentType.music,
              usageType: Platform.isAndroid
                  ? (_dndOverrideEnabled
                      ? AndroidUsageType.alarm
                      : AndroidUsageType.assistanceAccessibility)
                  : AndroidUsageType.assistanceSonification,
              audioFocus: AndroidAudioFocus.none,
            ),
          ),
        );
      } catch (e) {
        debugPrint('FocusToneService setAudioContext skipped: $e');
      }

      try {
        await _player!.setBalance(-1.0); // Left speaker only when supported.
      } catch (e) {
        debugPrint('FocusToneService setBalance skipped: $e');
      }

      await _player!.setVolume(_volume);
      _initialized = true;
      _available = true;
      _lastError = null;
    } on MissingPluginException catch (e) {
      _available = false;
      _lastError = 'Audio plugin unavailable on this target/build. Fully stop and run on Android emulator/device.';
      debugPrint('FocusToneService MissingPluginException: $e');
      notifyListeners();
    } catch (e) {
      _lastError = 'Audio init failed: $e';
      debugPrint('FocusToneService init error: $e');
      notifyListeners();
    }
  }

  Future<void> toggle() async {
    if (_isPlaying) {
      await stop();
    } else {
      await start();
    }
  }

  Future<void> start() async {
    await init();
    if (!_available || _player == null) return;
    try {
      final wav = _buildLeft40HzClickWav();
      await _player!.play(BytesSource(wav));
      _isPlaying = true;
      _lastError = null;
    } on MissingPluginException catch (e) {
      _available = false;
      _isPlaying = false;
      _lastError = 'Audio plugin unavailable on this target/build. Fully stop and run on Android emulator/device.';
      debugPrint('FocusToneService start MissingPluginException: $e');
    } catch (e) {
      _isPlaying = false;
      _lastError = 'Tone start failed: $e';
      debugPrint('FocusToneService start error: $e');
    }
    notifyListeners();
  }

  Future<void> stop() async {
    if (_player != null) {
      await _player!.stop();
    }
    _isPlaying = false;
    notifyListeners();
  }

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    if (_player != null) {
      await _player!.setVolume(_volume);
    }
    notifyListeners();
  }

  Future<void> setDndOverrideEnabled(bool enabled) async {
    if (_dndOverrideEnabled == enabled) return;
    _dndOverrideEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dnd_override_enabled', enabled);

    final wasPlaying = _isPlaying;
    if (_player != null) {
      await _player!.stop();
      await _player!.dispose();
      _player = null;
    }
    _initialized = false;
    _isPlaying = false;

    if (wasPlaying) {
      await start();
      return;
    }
    notifyListeners();
  }

  @override
  Future<void> dispose() async {
    if (_player != null) {
      await _player!.dispose();
    }
    super.dispose();
  }

  Uint8List _buildLeft40HzClickWav() {
    const sampleRate = 44100;
    const durationSeconds = 30.0;
    const channels = 2;
    const bitsPerSample = 16;
    final totalFrames = (sampleRate * durationSeconds).toInt();

    final bytesPerSample = bitsPerSample ~/ 8;
    final dataSize = totalFrames * channels * bytesPerSample;
    final totalSize = 44 + dataSize;
    final buffer = BytesBuilder(copy: false);

    void writeString(String s) => buffer.add(s.codeUnits);
    void writeUint32(int v) => buffer.add([
          v & 0xFF,
          (v >> 8) & 0xFF,
          (v >> 16) & 0xFF,
          (v >> 24) & 0xFF,
        ]);
    void writeUint16(int v) => buffer.add([
          v & 0xFF,
          (v >> 8) & 0xFF,
        ]);

    writeString('RIFF');
    writeUint32(totalSize - 8);
    writeString('WAVE');
    writeString('fmt ');
    writeUint32(16);
    writeUint16(1);
    writeUint16(channels);
    writeUint32(sampleRate);
    writeUint32(sampleRate * channels * bytesPerSample);
    writeUint16(channels * bytesPerSample);
    writeUint16(bitsPerSample);
    writeString('data');
    writeUint32(dataSize);

    const clickHz = 40.0;
    const duty = 0.18;
    const amp = 0.62;

    for (var i = 0; i < totalFrames; i++) {
      final phase = ((i * clickHz) / sampleRate) % 1.0;
      final pulse = phase < duty ? amp : 0.0;
      final sample = (pulse * 32767.0).toInt();

      // Left channel carries the click, right channel is silent.
      final leftLo = sample & 0xFF;
      final leftHi = (sample >> 8) & 0xFF;
      buffer.add([leftLo, leftHi, 0x00, 0x00]);
    }

    return buffer.takeBytes();
  }
}
