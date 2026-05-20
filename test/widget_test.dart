import 'package:blackout_sound/domain/models/sound_item.dart';
import 'package:blackout_sound/ui/widgets/sound_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 플러그인 비의존 위젯 스모크: 새 글라스 SoundCard 인터랙션 검증.
void main() {
  SoundItem makeItem({required bool playing}) => SoundItem(
        id: 'sleep_test',
        category: SoundCategory.sleep,
        names: const {'ko': '테스트', 'en': 'Test'},
        emoji: '🌧️',
        filePath: 'assets/sounds/sleep_test.ogg',
        defaultVolume: 0.5,
        volume: 0.5,
        isPlaying: playing,
      );

  testWidgets('SoundCard OFF: 이름/이모지 표시, 슬라이더 숨김', (tester) async {
    var toggled = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SoundCard(
          item: makeItem(playing: false),
          onToggle: (_) => toggled = true,
          onVolume: (_) {},
        ),
      ),
    ));
    expect(find.text('테스트'), findsOneWidget);
    expect(find.text('🌧️'), findsOneWidget);
    // ActivePulse 무한 애니메이션 때문에 pumpAndSettle 불가 → 짧게 pump
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(Slider), findsNothing);
    await tester.tap(find.byType(Switch));
    expect(toggled, isTrue);
  });

  testWidgets('SoundCard ON: 슬라이더 노출 + "재생 중" 라벨', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SoundCard(
          item: makeItem(playing: true),
          onToggle: (_) {},
          onVolume: (_) {},
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(Slider), findsOneWidget);
    expect(find.text('재생 중'), findsOneWidget);
    final s = tester.widget<Slider>(find.byType(Slider));
    expect(s.onChanged, isNotNull);
  });
}
