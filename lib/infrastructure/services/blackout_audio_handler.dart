import 'package:audio_service/audio_service.dart';

import '../../l10n/strings.dart';
import 'audio_service.dart' as eng;
import 'playback_notifier.dart';

/// audio_service 브리지 핸들러.
///
/// 14트랙 멀티트랙 엔진([eng.AudioService])을 감싸 **단일 묶음 알림**을
/// 노출한다(개별 트랙명 X — 정책: "블랙아웃 사운드 재생 중 (N)").
/// 알림 컨트롤(재생/일시정지/정지)은 엔진의 resumeAll/pauseAll/stopAll로
/// 매핑한다. presentation은 [PlaybackNotifier]로만 접근한다.
class BlackoutAudioHandler extends BaseAudioHandler
    implements PlaybackNotifier {
  final eng.AudioService _engine;

  BlackoutAudioHandler(this._engine);

  @override
  Future<void> play() async {
    await _engine.resumeAll();
    _emit(true);
  }

  @override
  Future<void> pause() async {
    await _engine.pauseAll();
    _emit(false);
  }

  @override
  Future<void> stop() async {
    await _engine.stopAll(fadeOut: Duration.zero);
    mediaItem.add(null);
    playbackState.add(PlaybackState(
      processingState: AudioProcessingState.idle,
      playing: false,
    ));
  }

  @override
  Future<void> mixChanged(int activeCount) async {
    if (activeCount <= 0) {
      await stop();
      return;
    }
    mediaItem.add(MediaItem(
      id: 'blackout-mix',
      title: '${Strings.t('nowPlaying')} ($activeCount)',
      playable: false,
    ));
    _emit(true);
  }

  void _emit(bool playing) {
    playbackState.add(PlaybackState(
      controls: [
        playing ? MediaControl.pause : MediaControl.play,
        MediaControl.stop,
      ],
      systemActions: const {
        MediaAction.play,
        MediaAction.pause,
        MediaAction.stop,
      },
      processingState: AudioProcessingState.ready,
      playing: playing,
    ));
  }
}
