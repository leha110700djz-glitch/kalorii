# Add project specific ProGuard rules here.
# You can control the set of applied configuration files using the
# proguardFiles setting in build.gradle.

# For more details, see
#   http://developer.android.com/guide/developing/tools/proguard.html

# If your project uses WebView with JS, uncomment the following
# and specify the fully qualified class name to the JavaScript interface
# class:
#-keepclassmembers class fqcn.of.javascript.interface.for.webview {
#   public *;
#}

# Uncomment this to preserve the line number information for
# debugging stack traces.
#-keepattributes SourceFile,LineNumberTable

# If you keep the line number information, uncomment this to
# hide the original source file name.
#-renamesourcefileattribute SourceFile

# ==================== YooKassa Payment SDK ====================
# Keep YooKassa classes
-keep class ru.yoomoney.sdk.** { *; }
-keepclassmembers class ru.yoomoney.sdk.** { *; }
-dontwarn ru.yoomoney.sdk.**

# Keep YooKassa Payments Flutter plugin
-keep class ru.yoomoney.sdk.yookassa_payments_flutter.** { *; }
-dontwarn ru.yoomoney.sdk.yookassa_payments_flutter.**

# ==================== VK SDK (used by YooKassa) ====================
# VK SDK classes are optional for YooKassa
# If VK SDK is not used, we can safely ignore these warnings
-dontwarn com.vk.api.sdk.**
-dontwarn com.vk.dto.**
-dontwarn com.vk.id.**

# If you want to use VK authorization in YooKassa, add VK SDK dependency:
# implementation("com.vk:android-sdk-core:4.1.0")
# implementation("com.vk:android-sdk-api:4.1.0")
# implementation("com.vk.id:onetap-compose:1.0.0")

# For now, we keep VK classes if they exist
-keep class com.vk.api.sdk.** { *; }
-keep class com.vk.dto.** { *; }
-keep class com.vk.id.** { *; }

# ==================== Kotlin ====================
-dontwarn kotlin.**
-keepclassmembers class **$WhenMappings {
    <fields>;
}
-keepclassmembers class kotlin.Metadata {
    public <methods>;
}
-assumenosideeffects class kotlin.jvm.internal.Intrinsics {
    static void checkParameterIsNotNull(java.lang.Object, java.lang.String);
}

# ==================== Coroutines ====================
-keepnames class kotlinx.coroutines.internal.MainDispatcherFactory {}
-keepnames class kotlinx.coroutines.CoroutineExceptionHandler {}
-keepclassmembers class kotlinx.coroutines.** {
    volatile <fields>;
}
-dontwarn kotlinx.coroutines.**

# ==================== Retrofit / OkHttp ====================
-dontwarn okhttp3.**
-dontwarn okio.**
-keepattributes Signature
-keepattributes Annotation
-keep class okhttp3.** { *; }
-keep interface okhttp3.** { *; }
-dontwarn javax.annotation.**
-keepclasseswithmembers class * {
    @retrofit2.http.* <methods>;
}

# ==================== Gson ====================
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**
-keep class com.google.gson.** { *; }
-keep class * implements com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer

# ==================== Firebase ====================
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# ==================== Flutter ====================
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# ==================== General ====================
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes Exception
-keepattributes InnerClasses
-keepattributes EnclosingMethod

