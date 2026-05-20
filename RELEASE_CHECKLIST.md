# 출시 체크리스트 — Blackout Sound

(Phase2 Step5-10 기준. 코드/구성 완료분은 ✅, 사용자/실기기/외부 작업은 ☐)

## 코드·빌드
- ✅ 레이어드+MVVM, 전 dart 파일 ≤200줄, analyze 0건, 단위/위젯 테스트 그린
- ✅ AdMob ID 분리(Android=Gradle 프로퍼티, iOS=xcconfig Secrets, 단위 ID=dart-define)
- ✅ audio_service 백그라운드 + 단일 묶음 알림, ATT(NPA fallback)
- ☐ **14개 `.m4a` 사운드 파일 `assets/sounds/` 배치**(M4A AAC, loop-ready)
- ☐ **SKAdNetworkItems 전체 리스트**: AdMob 콘솔 다운로드 파일로 `Info.plist` 갱신(현재 1개)
- ☐ AdMob 실 ID 발급: 앱 ID(Android/iOS) + 배너(2) + 전면(2)
- ☐ 릴리즈 빌드에 실 ID 주입 1회 검증

## 서명·키스토어
- ✅ `signingConfigs.release`(key.properties 없으면 명시적 실패), `.gitignore` 등록
- ☐ **키스토어 생성·백업** — 분실 시 업데이트 영구 불가. 암호화 USB 등 다중 백업
- ☐ `android/key.properties` 작성(템플릿 복사)

## 자산
- ☐ 앱 아이콘 1024×1024(불투명) + adaptive 전경 + 스플래시 → `assets/icon/`
- ☐ `dart run flutter_launcher_icons` / `flutter_native_splash:create` 실행
- ☐ Play 스크린샷·피처그래픽(1024×500), iOS 스크린샷(6.7"/6.5")
- ☐ 짧은/긴 설명 한·영

## 법적
- ☐ 개인정보처리방침 URL 호스팅 [TODO: PRIVACY_URL]
- ☐ 이용약관 URL 호스팅 [TODO: TERMS_URL]
- ☐ Play 데이터 안전 / App Privacy 답변(광고 SDK·추적 반영)
- ☐ 연락처: help@sphinfo.co.kr
- ☐ 혼합 연령/아동 정책 검토

## ATT·정책
- ✅ ATT 안내 다국어(ko/en InfoPlist.strings) + 영어 fallback
- ☐ SKAdNetworkItems AdMob 최신 리스트 적용(위 코드·빌드 항목)
- ☐ AdMob 정책 재점검(완전검정 위 광고 X / 페이드 중 X — 코드상 충족, 실기기 확인)

## 실기기 스모크 (Step 6 / 출시 전)
- ☐ 14트랙 재생·동시 3개 볼륨 독립
- ☐ 슬립 타이머 페이드아웃 / 블랙아웃·더블탭·음악 유지
- ☐ 강제종료 후 재시작 → UI 복원·자동재생 X
- ☐ 배너·전면(테스트→실 ID) 표시 / 비행기모드 실패에도 정상
- ☐ iOS ATT 팝업 정상 / 안드·iOS 백그라운드 오디오 지속·알림 표시
- ☐ 14트랙 동시 메모리·CPU 점검

## 스토어 셋업·제출
- ☐ Google Play Console 등록 / App Store Connect 가입
- ☐ AdMob 앱 등록·연동
- ☐ 안드 내부테스트 / iOS TestFlight 1차
- ☐ 베타 → 프로덕션 승격 / App Store 심사 제출 / 거절 대응 템플릿
