# HBKG Sound Level Meter Studio - R8 / ProGuard Optimization Rules
# Android 10+ (API 29-35) Release Configuration

# 1. Preserve Flutter Embedding & Architecture
-keep class io.flutter.** { *; }
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }

# 2. Preserve HBKG Application Classes
-keep class com.gadash.hbkg.** { *; }

# 3. Preserve Native FFI Calls & JNI Bindings
-keepclasseswithmembernames class * {
    native <methods>;
}
-keep class dart.ffi.** { *; }

# 4. SQLite / SQLite3 Native Libraries & FFI Interop
-keep class org.sqlite.** { *; }
-keep class com.tekartik.sqflite.** { *; }
-dontwarn org.sqlite.**

# 5. Share Plus & Android FileProvider
-keep class dev.fluttercommunity.plus.share.** { *; }
-keep class androidx.core.content.FileProvider { *; }

# 6. JSON & Serialization Models
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable
-keepattributes Signature

# 7. Play Store Deferred Components Suppressions (Standard Flutter R8)
-dontwarn com.google.android.play.core.**
