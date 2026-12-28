# ==============================================================================
# Flutter / Android ProGuard & R8 Optimization Rules
# ==============================================================================

# ------------------------------------------------------------------------------
# 1. Attributes & Annotations Preservation
# ------------------------------------------------------------------------------
# Preserve annotations, generic signatures, inner classes, enclosing methods,
# source file names, and line numbers. Required for Flutter/Dart interop and crash reporting.
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod,SourceFile,LineNumberTable
-keepattributes RuntimeVisibleAnnotations,RuntimeVisibleParameterAnnotations
-keepattributes RuntimeInvisibleAnnotations,RuntimeInvisibleParameterAnnotations

# ------------------------------------------------------------------------------
# 2. Flutter Engine & Plugin Baseline Rules
# ------------------------------------------------------------------------------
# Preserve core Flutter engine interfaces and channels called via reflection/JNI.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.provider.** { *; }
-keep class io.flutter.plugin.common.** { *; }

# Preserve all Flutter plugin classes and suppress missing class warnings
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.plugins.**

# Preserve GeneratedPluginRegistrant which registers all Flutter plugins
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }

# Preserve app MainActivity
-keep class com.app.threado.MainActivity { *; }

# Preserve Enum values and valueOf methods called dynamically
-keepclassmembers class * extends java.lang.Enum {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Preserve @Keep annotations
-keep class androidx.annotation.Keep
-keep @androidx.annotation.Keep class * { *; }
-keepclassmembers class * {
    @androidx.annotation.Keep *;
}

# ------------------------------------------------------------------------------
# 3. Native Plugin & Third-Party Library Keep Rules
# ------------------------------------------------------------------------------

# Firebase & Google Play Services
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**

# Camera & CameraX (io.flutter.plugins.camerax / androidx.camera)
-keep class io.flutter.plugins.camerax.** { *; }
-keep class androidx.camera.** { *; }
-dontwarn androidx.camera.**

# Connectivity Plus (dev.fluttercommunity.plus.connectivity)
-keep class dev.fluttercommunity.plus.connectivity.** { *; }

# Device Info Plus (dev.fluttercommunity.plus.device_info)
-keep class dev.fluttercommunity.plus.device_info.** { *; }

# Flutter Secure Storage (com.it_nomads.fluttersecurestorage)
# Uses KeyStore and Android cryptographic APIs via reflection
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# Image Picker (io.flutter.plugins.imagepicker)
-keep class io.flutter.plugins.imagepicker.** { *; }

# Path Provider (io.flutter.plugins.pathprovider)
-keep class io.flutter.plugins.pathprovider.** { *; }

# Permission Handler (com.baseflow.permissionhandler)
-keep class com.baseflow.permissionhandler.** { *; }

# Shared Preferences (io.flutter.plugins.sharedpreferences)
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# Sqflite (com.tekartik.sqflite)
-keep class com.tekartik.sqflite.** { *; }

# URL Launcher (io.flutter.plugins.urllauncher)
-keep class io.flutter.plugins.urllauncher.** { *; }

# Video Player & Media3 / ExoPlayer (io.flutter.plugins.videoplayer)
-keep class io.flutter.plugins.videoplayer.** { *; }
-dontwarn androidx.media3.**

# Java 8+ API Desugaring warnings suppressor
-dontwarn j$.**

# ------------------------------------------------------------------------------
# 4. Google Play Core (Flutter Deferred Components Unused Dependency Warnings)
# ------------------------------------------------------------------------------
# Suppress R8 missing class warnings for optional Google Play Core classes
# referenced by Flutter engine's PlayStoreDeferredComponentManager when deferred
# components / Play Feature Delivery are not used.
-dontwarn com.google.android.play.core.splitcompat.SplitCompatApplication
-dontwarn com.google.android.play.core.splitinstall.SplitInstallException
-dontwarn com.google.android.play.core.splitinstall.SplitInstallManager
-dontwarn com.google.android.play.core.splitinstall.SplitInstallManagerFactory
-dontwarn com.google.android.play.core.splitinstall.SplitInstallRequest$Builder
-dontwarn com.google.android.play.core.splitinstall.SplitInstallRequest
-dontwarn com.google.android.play.core.splitinstall.SplitInstallSessionState
-dontwarn com.google.android.play.core.splitinstall.SplitInstallStateUpdatedListener
-dontwarn com.google.android.play.core.tasks.OnFailureListener
-dontwarn com.google.android.play.core.tasks.OnSuccessListener
-dontwarn com.google.android.play.core.tasks.Task
