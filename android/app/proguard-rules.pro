# Lindungi Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Lindungi Firebase & Google Services
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-keep class androidx.** { *; }

# === LINDUNGI PIGEON (PENYEBAB ERROR KAMU) ===
-keep class dev.flutter.pigeon.** { *; }
-keep interface dev.flutter.pigeon.** { *; }
-keep class * extends io.flutter.plugin.common.MethodChannel$MethodCallHandler

# Lindungi Notifikasi
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# Matikan Warning
-dontwarn io.flutter.embedding.**
-dontwarn com.google.errorprone.annotations.**