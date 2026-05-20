# ProGuard/R8 keep 규칙 — release(minify+shrink) 빌드용.
# 각 규칙의 출처를 주석으로 명시한다.

# --- Flutter 코어 / Play Core (deferred components 경고 억제) ---
# 출처: https://docs.flutter.dev/deployment/android#shrinking-your-code-with-r8
-keep class io.flutter.** { *; }
-dontwarn io.flutter.embedding.**
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

# --- just_audio (ExoPlayer/media3 기반) ---
# 출처: https://pub.dev/packages/just_audio (Android setup) /
#       https://github.com/google/ExoPlayer proguard
-keep class com.google.android.exoplayer2.** { *; }
-dontwarn com.google.android.exoplayer2.**
-keep class androidx.media3.** { *; }
-dontwarn androidx.media3.**

# --- audio_service ---
# 출처: https://pub.dev/packages/audio_service (Android setup)
-keep class com.ryanheise.audioservice.** { *; }
-keep class androidx.media.** { *; }

# --- google_mobile_ads ---
# 출처: https://developers.google.com/admob/flutter/quick-start
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.** { *; }
-dontwarn com.google.android.gms.ads.**

# --- shared_preferences ---
# 출처: https://pub.dev/packages/shared_preferences (특별 규칙 불요,
#       방어적 keep). 플러그인 자체 consumer 규칙 우선.
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# --- app_tracking_transparency ---
# 출처: https://pub.dev/packages/app_tracking_transparency
-keep class com.kasem.app_tracking_transparency.** { *; }

# 일반: 어노테이션/제네릭 시그니처 유지(리플렉션 안전)
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
