"""Writes Android resources for the home-screen widget and app shortcuts.

Run from anywhere:  python design/brand/build_android_res.py
"""
from pathlib import Path

RES = Path(__file__).resolve().parents[2] / "android" / "app" / "src" / "main" / "res"
ORANGE = "#FF9500"


def write(rel, text):
    p = RES / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text.strip() + "\n", encoding="utf-8")


def rrect(x, y, w, h, r):
    """Rounded rectangle as a vector-drawable path."""
    return (f"M{x + r},{y} H{x + w - r} A{r},{r} 0 0 1 {x + w},{y + r} "
            f"V{y + h - r} A{r},{r} 0 0 1 {x + w - r},{y + h} H{x + r} "
            f"A{r},{r} 0 0 1 {x},{y + h - r} V{y + r} A{r},{r} 0 0 1 {x + r},{y} Z")


# Same geometry as build_mark.py (lowercase f with a dumbbell crossbar).
BAR_Y = 47
MARK = f"""
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="100" android:viewportHeight="100">
  <path android:pathData="M47,88 V38 Q47,14 72,14" android:strokeColor="{ORANGE}"
      android:strokeWidth="15" android:strokeLineCap="round" android:fillColor="#00000000"/>
  <path android:pathData="M30,{BAR_Y} H64" android:strokeColor="{ORANGE}"
      android:strokeWidth="7" android:strokeLineCap="butt" android:fillColor="#00000000"/>
  <path android:fillColor="{ORANGE}" android:pathData="{rrect(22, BAR_Y - 13, 9, 26, 3.5)}"/>
  <path android:fillColor="{ORANGE}" android:pathData="{rrect(63, BAR_Y - 13, 9, 26, 3.5)}"/>
  <path android:fillColor="{ORANGE}" android:pathData="{rrect(16.5, BAR_Y - 8.5, 7, 17, 2.5)}"/>
  <path android:fillColor="{ORANGE}" android:pathData="{rrect(70.5, BAR_Y - 8.5, 7, 17, 2.5)}"/>
</vector>"""

# Material Icons (Apache 2.0), tinted FitMe orange, for the shortcut menu.
SHORTCUT_ICONS = {
    "ic_shortcut_scan": "M12,12m-3.2,0a3.2,3.2 0,1 1,6.4 0a3.2,3.2 0,1 1,-6.4 0M9,2L7.17,4H4c-1.1,0 -2,0.9 -2,2v12c0,1.1 0.9,2 2,2h16c1.1,0 2,-0.9 2,-2V6c0,-1.1 -0.9,-2 -2,-2h-3.17L15,2H9zM12,17c-2.76,0 -5,-2.24 -5,-5s2.24,-5 5,-5 5,2.24 5,5 -2.24,5 -5,5z",
    "ic_shortcut_chat": "M20,2H4c-1.1,0 -2,0.9 -2,2v18l4,-4h14c1.1,0 2,-0.9 2,-2V4c0,-1.1 -0.9,-2 -2,-2z",
    "ic_shortcut_workout": "M20.57,14.86L22,13.43 20.57,12 17,15.57 8.43,7 12,3.43 10.57,2 9.14,3.43 7.71,2 5.57,4.14 4.14,2.71 2.71,4.14l1.43,1.43L2,7.71l1.43,1.43L2,10.57 3.43,12 7,8.43 15.57,17 12,20.57 13.43,22l1.43,-1.43L16.29,22l2.14,-2.14 1.43,1.43 1.43,-1.43 -1.43,-1.43L22,16.29z",
    "ic_shortcut_search": "M15.5,14h-0.79l-0.28,-0.27C15.41,12.59 16,11.11 16,9.5 16,5.91 13.09,3 9.5,3S3,5.91 3,9.5 5.91,16 9.5,16c1.61,0 3.09,-0.59 4.23,-1.57l0.27,0.28v0.79l5,4.99L20.49,19l-4.99,-5zM9.5,14C7.01,14 5,11.99 5,9.5S7.01,5 9.5,5 14,7.01 14,9.5 11.99,14 9.5,14z",
}


def main():
    write("drawable/ic_fitme_mark.xml", MARK)
    for name, path in SHORTCUT_ICONS.items():
        # 24-unit icon centred in a 36-unit canvas so launchers don't crowd it.
        write(f"drawable/{name}.xml", f"""
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="36dp" android:height="36dp"
    android:viewportWidth="36" android:viewportHeight="36">
  <group android:translateX="6" android:translateY="6">
    <path android:fillColor="{ORANGE}" android:pathData="{path}"/>
  </group>
</vector>""")

    write("drawable/widget_bg.xml", """
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
  <solid android:color="@color/widget_surface"/>
  <corners android:radius="22dp"/>
</shape>""")
    write("drawable/widget_pill_primary.xml", f"""
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
  <solid android:color="{ORANGE}"/>
  <corners android:radius="18dp"/>
</shape>""")
    write("drawable/widget_pill_secondary.xml", """
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
  <solid android:color="@color/widget_fill"/>
  <corners android:radius="18dp"/>
</shape>""")
    write("drawable/widget_progress.xml", f"""
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
  <item android:id="@android:id/background">
    <shape><solid android:color="@color/widget_fill"/><corners android:radius="3dp"/></shape>
  </item>
  <item android:id="@android:id/progress">
    <clip><shape><solid android:color="{ORANGE}"/><corners android:radius="3dp"/></shape></clip>
  </item>
</layer-list>""")

    colors = """
<resources>
  <color name="widget_surface">{surface}</color>
  <color name="widget_fill">{fill}</color>
  <color name="widget_text_primary">{text}</color>
  <color name="widget_text_secondary">{text2}</color>
  <color name="widget_protein">{protein}</color>
</resources>"""
    write("values/widget_colors.xml", colors.format(
        surface="#FFFFFF", fill="#EEEEF0", text="#1C1C1E", text2="#6C6C70", protein="#0062CC"))
    write("values-night/widget_colors.xml", colors.format(
        surface="#1C1C1E", fill="#2C2C2E", text="#FFFFFF", text2="#AEAEB2", protein="#409CFF"))

    write("values/widget_strings.xml", """
<resources>
  <string name="widget_description">Calories left today, with one-tap Scan and Chat</string>
  <string name="widget_today">Today</string>
  <string name="widget_kcal_left">kcal left</string>
  <string name="widget_scan">Scan</string>
  <string name="widget_chat">Chat</string>
</resources>""")

    write("xml/fitme_widget_info.xml", """
<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"
    android:description="@string/widget_description"
    android:initialLayout="@layout/fitme_widget"
    android:previewLayout="@layout/fitme_widget"
    android:minWidth="250dp"
    android:minHeight="140dp"
    android:minResizeWidth="180dp"
    android:minResizeHeight="140dp"
    android:targetCellWidth="4"
    android:targetCellHeight="2"
    android:resizeMode="horizontal|vertical"
    android:updatePeriodMillis="1800000"
    android:widgetCategory="home_screen" />""")
    print("android resources written")


if __name__ == "__main__":
    main()
