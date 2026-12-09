# Proguard / R8 rules for GamesApp
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod

# Keep all serializable data models intact for JSON export & Cloud Sync
-keep class nl.nnbp.gamesapp.data.model.** { *; }

# Kotlinx Serialization
-keepclassmembers class * {
    *** Companion;
}
-keepclasseswithmembers class * {
    kotlinx.serialization.KSerializer serializer(...);
}
-keep,allowobfuscation,allowshrinking class * {
    <fields>;
}
-dontwarn kotlinx.serialization.**
