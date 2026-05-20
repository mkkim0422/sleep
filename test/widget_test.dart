import 'package:blackout_sound/domain/models/sound_item.dart';
import 'package:blackout_sound/ui/widgets/sound_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 플러그인 비의존 위젯 스모크: SoundCard 렌더 + OFF 시 슬라이더 잠금.
void main() {
  final item = SoundItem(
    id: 'sleep_test',
    category: SoundCategory.sleep,
    names: const {'ko': '테스트', 'en': 'Test'},
    emoji: '🌧️',
    filePath: 'assets/sounds/sleep_test.m4a',
    defaultVolume: 0.5,
  );

  testWidgets('SoundCard 렌더 및 OFF 시 슬라이더 비활성', (tester) async {
    var toggled = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SoundCard(
          item: item,
          onToggle: (_) => toggled = true,
          onVolume: (_) {},
        ),
      ),
    ));

    expect(find.text('테스트'), findsOneWidget);
    expect(find.text('🌧️'), findsOneWidget);

    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.onChanged, isNull); // isPlaying=false → 비활성

    await tester.tap(find.byType(Switch));
    expect(toggled, isTrue);
  });
}
