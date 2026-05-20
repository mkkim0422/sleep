# assets/icon/ — [TODO] 소스 이미지 필요

`flutter_launcher_icons` / `flutter_native_splash` 가 사용할 원본.
아래 파일을 이 폴더에 배치해야 아이콘·스플래시 생성이 가능하다.
(이 .md는 폴더 존재 보장용 플레이스홀더)

| 파일 | 사양 | 용도 |
|---|---|---|
| `icon.png` | 1024×1024, 불투명 배경 | 앱 아이콘 본체 |
| `icon_foreground.png` | 1024×1024, 투명 배경 | Android 적응형 아이콘 전경 |
| `splash.png` | 중앙 로고(권장 ≤1152px) 투명 | 스플래시 이미지 |

배치 후 생성:
```
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```
배경색은 OLED 트루블랙 `#000000`(pubspec 설정 고정).
