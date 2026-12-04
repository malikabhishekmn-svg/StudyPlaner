# StudyPlaner R8 / ProGuard Keep Rules

# Flutter Engine & Plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# App & Native Receivers / Services / Widgets
-keep class com.roxyofficial.studyplan.** {
    *;
}
-keep public class * extends android.appwidget.AppWidgetProvider {
    public *;
}
-keep public class * extends android.widget.RemoteViewsService {
    public *;
}
-keep public class * implements android.widget.RemoteViewsService$RemoteViewsFactory {
    public *;
}
-keep public class * extends android.content.BroadcastReceiver {
    public *;
}

# HomeWidget Plugin
-keep class es.antonborri.home_widget.** {
    *;
}
-keepclassmembers class es.antonborri.home_widget.** {
    *;
}

# RemoteViews reflection setter methods
-keepclassmembers class android.widget.** {
    public void set*(***);
}

# Firebase Core, Auth & Cloud Firestore
-keep class com.google.firebase.** {
    *;
}
-keepclassmembers class com.google.firebase.** {
    *;
}
-keep class com.google.firestore.** {
    *;
}
-keep class io.grpc.** {
    *;
}
-keep class com.google.protobuf.** {
    *;
}
-dontwarn com.google.firebase.**
-dontwarn io.grpc.**
-dontwarn javax.annotation.**

# Google Sign-In & Play Services Auth
-keep class com.google.android.gms.auth.** {
    *;
}
-keep class com.google.android.gms.common.** {
    *;
}
-keep class com.google.android.gms.tasks.** {
    *;
}
-keepnames class * implements android.os.Parcelable
-keepclassmembers class * implements android.os.Parcelable {
    public static final ** CREATOR;
}

# flutter_local_notifications & scheduled JSON deserialization
-keep class com.dexterous.** {
    *;
}
-keepclassmembers class com.dexterous.** {
    *;
}

# Serialization, Annotations & JSON payloads
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes InnerClasses,EnclosingMethod
-keep class org.json.** {
    *;
}
-keep class com.google.gson.** {
    *;
}
# Ignore Play Core SplitCompat references inside FlutterPlayStoreSplitApplication
-dontwarn com.google.android.play.core.**
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }