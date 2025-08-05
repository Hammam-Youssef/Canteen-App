# Disable code shrinking for http/google API packages
-keep class com.google.** { *; }
-keep class io.flutter.** { *; }
-keep class okhttp3.** { *; }
-dontwarn okhttp3.**
-dontwarn com.google.**
