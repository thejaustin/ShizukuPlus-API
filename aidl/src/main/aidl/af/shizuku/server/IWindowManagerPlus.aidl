package af.shizuku.server;

import android.graphics.Rect;
import android.os.Bundle;

interface IWindowManagerPlus {
    /**
     * Force enable free-form resizing for a specific package,
     * bypassing the app's manifest restrictions.
     */
    void forceResizable(String packageName, boolean enabled);

    /**
     * Pin a window to a specific region of the screen (Desktop Mode).
     */
    void pinToRegion(int taskId, in Rect region);

    /**
     * Force an app into a system bubble.
     */
    void setAsBubble(int taskId, boolean enabled);

    /**
     * Configure the position and visibility of the Android 17 'Bubble Bar'.
     */
    void configureBubbleBar(in Bundle settings);

    /**
     * Set a window as 'Always on Top' using privileged flags.
     */
    void setAlwaysOnTop(int taskId, boolean enabled);

    /**
     * Force immersive mode (hide bars) for the entire system or specific app.
     */
    void setImmersiveMode(boolean enabled);

    /**
     * Force high refresh rate (120Hz+) in Samsung DeX mode.
     */
    void setDexHighRefreshRate(boolean enabled);

    /**
     * Get a list of visible windows and their basic properties.
     */
    Bundle getVisibleWindows();

    // New methods go at the end: the transaction codes of the ones above follow their order.

    /** Whether {@code feature} (see getSupportedFeatures) does something on this device. */
    boolean isFeatureSupported(String feature);

    /**
     * The features this device's Android really has, so apps can hide the rest: "force_resizable",
     * "pin_to_region", "bubble", "always_on_top", "immersive_mode", "dex_high_refresh_rate".
     */
    List<String> getSupportedFeatures();
}
