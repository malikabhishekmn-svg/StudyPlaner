# Flutter AppWidget, HomeWidget & Release Minification Keep Rules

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

-keep class com.roxyofficial.studyplan.** {
    *;
}

# Keep home_widget plugin & background/launch entry points
-keep class es.antonborri.home_widget.** {
    *;
}
-keepclassmembers class es.antonborri.home_widget.** {
    *;
}

# Keep RemoteViews reflection setter methods cleanly
-keepclassmembers class android.widget.** {
    public void set*(***);
}

# Keep JSON / Gson / serialization metadata for widget & model payloads
-keepattributes Signature
-keepattributes *Annotation*
-keep class org.json.** {
    *;
}
-keep class com.google.gson.** {
    *;
}
