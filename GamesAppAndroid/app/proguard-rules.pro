# Proguard / R8 rules for GamesApp
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod

# Keep all serializable data models intact for JSON export, Cloud Sync & Live Scoreboard
-keep class nl.nnbp.gamesapp.data.model.** { *; }
-keep class nl.nnbp.gamesapp.data.LiveScoreboardPayload { *; }
-keep class nl.nnbp.gamesapp.data.LiveScoreboardPlayer { *; }
-keep class nl.nnbp.gamesapp.data.LiveScoreboardPayload$$serializer { *; }
-keep class nl.nnbp.gamesapp.data.LiveScoreboardPlayer$$serializer { *; }
-keep class nl.nnbp.gamesapp.data.**$Companion { *; }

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
