import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const sampleRate = 22050;
final random = Random(42);

void main() {
  final directory = Directory('assets/audio')..createSync(recursive: true);
  var crowdRumble = 0.0;
  var crowdWash = 0.0;
  _writeWav('${directory.path}/crowd.wav', 12, (t) {
    final white = random.nextDouble() * 2 - 1;
    crowdRumble = crowdRumble * .965 + white * .035;
    crowdWash = crowdWash * .72 + white * .28;
    final swell = .72 + .16 * sin(t * pi / 3.1) + .08 * sin(t * pi / 1.35);
    final chantPulse = pow(max(0.0, sin(2 * pi * .72 * t)), 5).toDouble();
    final voices = sin(2 * pi * 118 * t) * .022 + sin(2 * pi * 173 * t) * .015;
    final distantClap = chantPulse * sin(2 * pi * 760 * t) * .025;
    return (crowdRumble * .72 + crowdWash * .075 + voices + distantClap) *
        swell;
  });
  _writeWav('${directory.path}/touch.wav', .085, (t) {
    final envelope = exp(-t * 45);
    return (sin(2 * pi * 150 * t) + (random.nextDouble() * 2 - 1) * .5) *
        envelope *
        .34;
  });
  _writeWav('${directory.path}/kick.wav', .22, (t) {
    final envelope = exp(-t * 18);
    return (sin(2 * pi * 92 * t) * .75 + sin(2 * pi * 185 * t) * .25) *
        envelope *
        .62;
  });
  _writeWav('${directory.path}/whistle.wav', .46, (t) {
    final attack = min(1.0, t * 24);
    final release = min(1.0, (.46 - t) * 11);
    final vibrato = 1 + sin(2 * pi * 8.5 * t) * .012;
    final breath = (random.nextDouble() * 2 - 1) * .018;
    return (sin(2 * pi * 2140 * vibrato * t) * .29 +
            sin(2 * pi * 4280 * t) * .035 +
            breath) *
        attack *
        release;
  });
  _writeWav('${directory.path}/double_whistle.wav', 1.25, (t) {
    final local = t < .5
        ? t
        : t > .7
        ? t - .7
        : -1.0;
    if (local < 0 || local > .48) return 0;
    final attack = min(1.0, local * 35);
    final release = min(1.0, (.48 - local) * 16);
    return (sin(2 * pi * 2110 * local) * .31 +
            sin(2 * pi * 4220 * local) * .035) *
        attack *
        release;
  });
  _writeWav('${directory.path}/goal.wav', 2.8, (t) {
    final envelope = min(1.0, t * 5) * min(1.0, (2.8 - t) * 2);
    final roar = (random.nextDouble() * 2 - 1) * .20;
    final chant = sin(2 * pi * (180 + sin(t * 5) * 28) * t) * .055;
    return (roar + chant) * envelope;
  });
}

void _writeWav(String path, double seconds, double Function(double) sample) {
  final count = (sampleRate * seconds).round();
  final dataSize = count * 2;
  final bytes = Uint8List(44 + dataSize);
  final data = ByteData.sublistView(bytes);
  void text(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      bytes[offset + i] = value.codeUnitAt(i);
    }
  }

  text(0, 'RIFF');
  data.setUint32(4, 36 + dataSize, Endian.little);
  text(8, 'WAVE');
  text(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, dataSize, Endian.little);
  for (var i = 0; i < count; i++) {
    final value = sample(i / sampleRate).clamp(-1.0, 1.0);
    data.setInt16(44 + i * 2, (value * 32767).round(), Endian.little);
  }
  File(path).writeAsBytesSync(bytes);
}
