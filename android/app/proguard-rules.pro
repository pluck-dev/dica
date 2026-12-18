# ML Kit face mesh(mediapipe)가 시작할 때 WorkManager DB를 만든다. R8이 Room 구현 클래스를 지우면 앱이 켜지자마자 죽는다.
-keep class androidx.work.** { *; }
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.room.** { *; }
-keep class com.google.mediapipe.** { *; }
-dontwarn com.google.mediapipe.**
