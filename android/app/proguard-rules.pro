# Suppress R8 missing-class warnings for optional Google ML Kit text scripts
# (Learnova uses Latin script recognition; unused CJK/Devanagari models are not bundled)
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
