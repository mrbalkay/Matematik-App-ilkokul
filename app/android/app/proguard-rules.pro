# Hatırlatma eklentisi takvimi Gson ile telefona yazar; yeniden başlatmada ve uygulama güncellenince aynı adlarla okunmalıdır.
-keep class com.dexterous.** { *; }
-keepattributes Signature, *Annotation*, InnerClasses, EnclosingMethod
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
