# Blackout Sound — 배터리 절약형 암전 백색소음 앱

iOS/Android 실전 출시를 목표로 하는 멀티트랙 백색소음 앱. 화면을 암전(블랙아웃)시켜
배터리 소모를 최소화하면서 무한 루프 사운드를 백그라운드에서 안정적으로 재생한다.

## 아키텍처 — Layered + MVVM

```
lib/
├─ domain/                 # 순수 비즈니스 모델 (프레임워크 의존 최소화)
│  └─ models/              # 불변(immutable) 데이터 객체
├─ infrastructure/         # 외부 세계와의 경계 (디바이스/플러그인)
│  └─ services/            # interface + 구현체(Mock/Real). UI는 interface만 의존
├─ application/            # ViewModel (ChangeNotifier/ValueNotifier)
│  └─ viewmodels/          # UI 상태와 서비스 오케스트레이션
└─ presentation/           # Widget (UI만 담당, 로직 금지)
   ├─ screens/
   └─ widgets/
```

의존성 방향(단방향): `presentation → application → infrastructure → domain`
domain은 어떤 상위 레이어도 import 하지 않는다.

## 엄격한 개발 규칙 (위반 시 PR 거부)

1. **파일당 200줄 이하 + 단일 책임(SRP).** 초과 시 책임 단위로 분할한다.
   모델 1개 = 파일 1개. 서비스 interface와 Mock은 동일 파일에 둔다(소형 한정).
2. **외부 상태관리 라이브러리 전면 금지.** Bloc / Riverpod / Provider / GetX 불가.
   상태관리는 Flutter 내장 `ChangeNotifier` + `ValueNotifier`로만 MVVM ViewModel 구현.
3. **서비스 레이어 추상화 강제.** 데이터 영속성·오디오 제어는 반드시 추상 interface로
   노출하고 UI/ViewModel은 구현체가 아닌 interface에 의존한다. (DIP)
4. **domain 모델은 불변.** 모든 변경은 `copyWith`로. `==`/`hashCode` 직접 구현.
5. **영속화 대상 모델은 순수 Dart.** Flutter import 금지, `toJson`/`fromJson` 필수.
6. **부수효과 격리.** I/O·플러그인 호출은 infrastructure 안에서만. ViewModel은 await로 위임.

## 빌드 & 실행

```bash
flutter pub get                       # 의존성 설치
flutter analyze                       # 정적 분석 (경고 0 유지)
flutter test                          # 단위 테스트 (서비스는 Mock으로 검증)
flutter run                           # 디버그 실행
flutter build apk --release           # Android 릴리스
flutter build ipa --release           # iOS 릴리스
```

## 개발 단계 (로드맵)

- [x] **1단계** 도메인 모델 + 인프라 서비스 뼈대 (interface + Mock)
- [ ] 2단계 ViewModel (ChangeNotifier) + 서비스 결선
- [ ] 3단계 Presentation (암전 화면 / 사운드 그리드 / 슬립 타이머)
- [ ] 4단계 실제 구현체 (shared_preferences / just_audio) 교체
- [ ] 5단계 백그라운드 오디오 세션 + 출시 준비
