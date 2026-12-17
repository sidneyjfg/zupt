# o Room cria estas classes por reflexão; sem o construtor o app fecha ao abrir (WorkManager, via anúncios)
-keep class * extends androidx.room.RoomDatabase { <init>(); }
