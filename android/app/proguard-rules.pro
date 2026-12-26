# The ads SDK pulls in Room 2.2.5, whose own rule keeps this class but not the constructor it calls by reflection: the app crashed at launch.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
