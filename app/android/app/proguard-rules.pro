# JNI / reflection users: keep sherpa-onnx and the ASR bridge intact.
-keep class com.k2fsa.sherpa.onnx.** { *; }
-keep class uz.yordamchi.yordamchi.** { *; }
-dontwarn com.google.android.play.core.**
