import 'package:audioplayers/audioplayers.dart';
import 'match_engine.dart';

class MatchAudio {
  MatchAudio(this.engine) {
    engine.addListener(_onEngine);
  }

  final MatchEngine engine;
  final AudioPlayer _crowd = AudioPlayer();
  final List<AudioPlayer> _effects = List.generate(4, (_) => AudioPlayer());
  int _effectIndex = 0;
  int _lastEventSerial = -1;
  bool enabled = true;
  bool _crowdStarted = false;

  Future<void> startCrowd() async {
    if (!enabled || _crowdStarted) return;
    _crowdStarted = true;
    await _crowd.setReleaseMode(ReleaseMode.loop);
    await _crowd.setVolume(.42);
    await _crowd.play(AssetSource('audio/crowd.wav'));
  }

  Future<void> toggleMute() async {
    enabled = !enabled;
    if (enabled) {
      _crowdStarted = false;
      await startCrowd();
    } else {
      _crowdStarted = false;
      await _crowd.stop();
      for (final player in _effects) {
        await player.stop();
      }
    }
  }

  Future<void> stopCrowd() async {
    _crowdStarted = false;
    await _crowd.stop();
  }

  void _onEngine() {
    if (!enabled || engine.eventSerial == _lastEventSerial) return;
    _lastEventSerial = engine.eventSerial;
    final text = engine.event;
    if (text.contains('GOOOOOOL')) {
      _play('goal.wav', .90);
    } else if (text.contains('CHUTE') ||
        text.contains('BOMBA') ||
        text.contains('DIRETO PARA O GOL') ||
        text.contains('COBRANÇA DE PÊNALTI')) {
      _play('kick.wav', .75);
    } else if (text.contains('FALTA') ||
        text.contains('PÊNALTI') ||
        text.contains('ESCANTEIO') ||
        text.contains('LATERAL') ||
        text.contains('TIRO DE META')) {
      _play('whistle.wav', .38);
    } else if (text.contains('INTERVALO') || text.contains('FIM DE JOGO')) {
      _play('double_whistle.wav', .44);
    } else if (text.contains('PASSE') ||
        text.contains('LANÇAMENTO') ||
        text.contains('CRUZAMENTO') ||
        text.contains('DIVIDIDA')) {
      _play('touch.wav', .50);
    }
  }

  Future<void> _play(String asset, double volume) async {
    final player = _effects[_effectIndex++ % _effects.length];
    await player.stop();
    await player.setVolume(volume);
    await player.play(AssetSource('audio/$asset'));
  }

  Future<void> dispose() async {
    engine.removeListener(_onEngine);
    await _crowd.dispose();
    for (final player in _effects) {
      await player.dispose();
    }
  }
}
