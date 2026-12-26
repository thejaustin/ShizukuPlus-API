package af.shizuku.server;

interface IOverlayManagerPlus {
    /**
     * Enable or disable a specific system overlay.
     */
    boolean setOverlayEnabled(String packageName, boolean enabled);

    /**
     * Change the priority of an overlay.
     */
    boolean setHighestPriority(String packageName);

    /**
     * List all installed overlays and their states.
     */
    List<String> getAllOverlays();

    /**
     * Replace one resource of an app (Android 12+, needs the server to run as root). Returns false
     * on any failure. Prefer setResourceOverlay, which can be undone and says what went wrong.
     */
    boolean injectResourceOverlay(String targetPackage, String resourceName, int type, String value);

    /**
     * [Ghost Bridge] Prepares an OverlayFS shadow mount for rootless system modification simulation.
     */
    boolean prepareShadowMount(String callingPackage, String partition);

    /**
     * [Samsung One UI 7+] Write `current_sec_active_themepackage` to the system settings table.
     *
     * On One UI 7+ (Android 15 / API 35+) Samsung shows a mandatory setup wizard the first time
     * a theme package is activated. Writing this setting before (or right after) enabling overlays
     * bypasses that flow entirely. Pass the overlay/theme package name that is being activated, or
     * pass null / empty string to clear the setting and reset to the default state.
     *
     * No-op (returns true) on non-Samsung devices.
     */
    boolean setActiveThemePackage(String packageName);

    // New methods go at the end: the transaction codes of the ones above follow their order.

    /**
     * Create or replace one of the caller's resource overlays and turn it on (Android 12+).
     *
     * `name` is the caller's own name for it: a letter, then letters, digits or underscores, 64 at
     * most. The three arrays are parallel. `types` are android.util.TypedValue types; `values` are
     * decimal, 0x… or #RRGGBB / #AARRGGBB, or plain text for TYPE_STRING.
     *
     * Throws UnsupportedOperationException when the server doesn't run as root (Android doesn't let
     * the shell user do this), IllegalArgumentException for a bad argument, and
     * IllegalStateException or SecurityException when the system refuses.
     */
    boolean setResourceOverlay(String name, String targetPackage, in String[] resourceNames, in int[] types, in String[] values);

    /** Turn one of the caller's resource overlays on or off. False if it has none by that name. */
    boolean setResourceOverlayEnabled(String name, boolean enabled);

    /** Turn off and delete one of the caller's resource overlays. False if it has none by that name. */
    boolean removeResourceOverlay(String name);

    /** The caller's resource overlays, as "name:true" (on) or "name:false" (off). */
    List<String> getResourceOverlays();

    /** The value {@code resourceName} ("package:type/name") has with every active overlay applied, or null. */
    String lookupResource(String packageName, String resourceName);
}
