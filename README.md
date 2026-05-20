# Blackout Sound (블랙아웃 사운드)

OLED 트루블랙 암전 + 14트랙 무한루프 백색소음 믹서. iOS/Android.
아키텍처·개발 규칙은 `CLAUDE.md` 참조.

## 빌드 / 실행

```bash
flutter pub get
flutter analyze        # 경고 0 유지
flutter test           # 단위/위젯 테스트
flutter run            # 디버그 (테스트 광고 ID 자동)
```

## AdMob ID 주입 (코드 하드코딩 금지)

| 플랫폼 | 주입 방식 | 디버그 fallback | Secrets 파일 |
|---|---|---|---|
| Android | `manifestPlaceholders` + `-PADMOB_APP_ID_ANDROID` | Gradle 테스트 ID | 없음(환경변수/CI) |
| iOS | xcconfig `$(ADMOB_APP_ID_IOS)` | `BlackoutSound.Debug.xcconfig` 테스트 ID | `BlackoutSound.Secrets.xcconfig` |

> iOS만 Secrets 파일을 쓰는 이유: Gradle은 `-P`/환경변수 주입이 쉬우나,
> Xcode는 환경변수 주입이 불안정해 파일 방식이 정석.

배너·전면 단위 ID는 양 플랫폼 모두 `--dart-define`으로 주입한다
(`lib/config/app_config.dart` 단일 진실원, 미주입·디버그 시 구글 테스트 ID).

### Android 릴리즈

```bash
flutter build appbundle --release \
  -PADMOB_APP_ID_ANDROID=ca-app-pub-XXXX~XXXX \
  --dart-define=ADMOB_BANNER_ID_ANDROID=ca-app-pub-XXXX/XXXX \
  --dart-define=ADMOB_INTERSTITIAL_ID_ANDROID=ca-app-pub-XXXX/XXXX
```

### iOS 릴리즈

1. AdMob 실 ID 발급: https://apps.admob.com (앱 ID 1 + 배너 1 + 전면 1)
2. Secrets 파일 생성(최초 1회, **절대 커밋 금지**):
   ```bash
   cp ios/Flutter/BlackoutSound.Secrets.template.xcconfig \
      ios/Flutter/BlackoutSound.Secrets.xcconfig
   # 생성 파일에 ADMOB_APP_ID_IOS_RELEASE 실 ID 입력
   ```
3. 빌드:
   ```bash
   flutter build ios --release --no-codesign \
     --dart-define=ADMOB_BANNER_ID_IOS=ca-app-pub-XXXX/XXXX \
     --dart-define=ADMOB_INTERSTITIAL_ID_IOS=ca-app-pub-XXXX/XXXX
   ```
4. Xcode에서 codesign + Archive (Apple Developer 계정 필요)

> ⚠️ **보안 경고**: `BlackoutSound.Secrets.xcconfig`는 `.gitignore`에
> 등록되어 있다. 절대 커밋하지 말 것. 릴리즈 빌드에서 Secrets가 없으면
> `GADApplicationIdentifier`가 빈 문자열이 되어 **런타임에 AdMob이
> crash**한다(의도된 강제 — 실 ID 누락 방치 방지). 커밋 전 항상
> `git status`로 Secrets 미추적을 확인하라.

## SKAdNetworkItems 갱신

iOS 14+ 광고 기여(attribution) 추적을 위해 AdMob 및 제휴 광고
네트워크의 SKAdNetwork ID가 `ios/Runner/Info.plist`에 필요하다.
구글이 주기적으로 권장 리스트를 갱신하므로 **분기 1회** 점검 권장.

권장 리스트 확보(우선순위):
1. **AdMob 콘솔 다운로드(정석)**: https://apps.admob.com → 앱 설정의
   SKAdNetwork ID 내보내기(기계 판독·완전). 추측·수기 입력 금지.
2. 공식 가이드: https://developers.google.com/admob/ios/ios14
   (SKAdNetwork 섹션, 페이지 하단 "Last updated" 날짜 확인)

갱신 절차:
1. 위 1번에서 최신 리스트를 받는다.
2. `ios/Runner/Info.plist`의 `SKAdNetworkItems` 배열을 교체한다
   (알파벳 순 정렬, 4-space 들여쓰기, 다중 라인 유지).
3. 배열 직전 XML 주석의 `출처`/`최종 갱신(YYYY-MM-DD)`을 갱신한다.
4. `git diff`로 변경 확인 후 커밋(실 ID 아님 — 공개 값이라 커밋 가능).

## 앱 아이콘 / 스플래시 생성

소스 이미지를 `assets/icon/`에 배치(사양: `README_TODO.md`) 후:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

배경/스플래시 색은 OLED 트루블랙 `#000000`(pubspec 고정).

## Android 릴리즈 서명

1. 키스토어 생성(1회, 사용자 작업):
   ```bash
   keytool -genkey -v -keystore ~/blackout-release.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias blackout
   ```
2. `key.properties` 생성(템플릿 복사 후 값 입력, **절대 커밋 금지**):
   ```bash
   cp android/key.properties.template android/key.properties
   ```
3. 빌드(키 없으면 release는 **명시적 실패** — debug 키 fallback 없음):
   ```bash
   flutter build appbundle --release \
     -PADMOB_APP_ID_ANDROID=ca-app-pub-XXXX~XXXX \
     --dart-define=ADMOB_BANNER_ID_ANDROID=ca-app-pub-XXXX/XXXX \
     --dart-define=ADMOB_INTERSTITIAL_ID_ANDROID=ca-app-pub-XXXX/XXXX
   ```

> ⚠️ **키스토어 분실 = 동일 패키지 스토어 업데이트 영구 불가.**
> `~/blackout-release.jks`와 비밀번호를 암호화 매체에 반드시 백업.

## 마스터 오디오 생성 (`tools/generate_master_audio.py`)

CC0 음원을 다운로드→마스터링(HPF/LUFS/transient-aware 루프 크로스페이드)
→M4A(AAC-LC 128k) 인코딩하여 `assets/sounds/` 와 `assets/licenses/credits.json`
을 만든다. **URL 추측 금지 — 모든 출처는 `tools/sources.json`에서 읽는다**.

### 사전 설치
```bash
pip install requests librosa soundfile numpy pyloudnorm scipy
# ffmpeg 는 시스템 PATH 에 등록되어 있어야 한다 (AAC 인코딩용)
```

### 사용 절차
1. `tools/sources.json` 의 14개 슬롯을 사용자가 직접 채운다.
   - `id` / `filename`: Flutter 카탈로그(`sound_item.dart`)의 14종 id와
     1:1 매칭. 파일명은 `<id>.m4a` 권장.
   - `source_url`: **사용자가 직접 검증한 원본 직접 다운로드 URL**(스크립트는
     URL 을 추측·검색하지 않는다).
   - `license` / `author` / `source_page`: 라이선스 표시 정보(`credits.json` 에 그대로 기록).
   - `apply_hpf`: 일반 `true`(40Hz HPF 적용). **심장박동·우주선 엔진 등 저주파
     캐릭터가 핵심인 트랙은 `false`**.
2. 실행:
   ```bash
   python tools/generate_master_audio.py --sources tools/sources.json
   ```
3. 출력:
   - `assets/sounds/<filename>.m4a` × 14
   - `assets/licenses/credits.json` (라이선스 화면이 로드)
4. **사람이 직접 들어보고 검증** — 이음새 자연스러움·라우드니스·HPF 결정
   타당성. 스크립트는 자동 빌드/테스트를 트리거하지 않는다.

### 마스터링 체인 (트랙당)
1. 다운로드 (`source_url` 만 사용)
2. 디코드 44100 Hz, 채널 보존(모노→모노, 스테레오→스테레오)
3. 무음 가장자리 트림
4. 40Hz HPF (`apply_hpf=true` 트랙만)
5. -20 LUFS 라우드니스 정규화(멀티트랙 동시 재생 안전)
6. 2초 등파워 루프 크로스페이드 — **librosa onset 검출로 transient 없는
   구간에 자동으로 슬라이스 이동**(±250ms 단위, 최대 4초 이동)
7. AAC-LC 128kbps M4A 인코딩 + `faststart` 무빙 헤더
