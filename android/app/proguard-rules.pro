# ==========================================
# Fix for google_mlkit_text_recognition R8 errors
# ==========================================
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.** { *; }

# Ignore warnings for optional ML Kit script classes that aren't used
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**