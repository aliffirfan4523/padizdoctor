# ONNX Runtime looks its Java classes up by name from native code, so release
# builds crash on the first scan if these are removed or renamed.
-keep class ai.onnxruntime.** { *; }
