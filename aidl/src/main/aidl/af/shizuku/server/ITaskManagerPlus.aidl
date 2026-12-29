package af.shizuku.server;

import android.os.Bundle;
import af.shizuku.server.ITaskStackCallback;

/**
 * Recent-tasks access for launchers and task switchers. Result Bundle keys are public
 * constants in rikka.shizuku.ShizukuPlusAPI.Tasks.
 */
interface ITaskManagerPlus {
    /**
     * Recent tasks of the calling app's user, newest first. {@code flags} are
     * ActivityManager.RECENT_* flags; RECENT_IGNORE_UNAVAILABLE is always applied.
     * Bundle: int[] "taskIds" and String[] "components" (flattened ComponentName, parallel
     * arrays). Empty Bundle on failure.
     */
    Bundle getRecentTasks(int maxNum, int flags);

    /**
     * The task's last screenshot as a HardwareBuffer (Parcelable) under "buffer".
     * Empty Bundle if there is none. The caller owns and must close the buffer.
     */
    Bundle getTaskThumbnail(int taskId);

    /** Brings a recent task to the front. {@code options} may be an ActivityOptions Bundle. */
    boolean startTaskFromRecents(int taskId, in Bundle options);

    /** Removes the task from recents and finishes its activities. Never touches accounts. */
    boolean removeTask(int taskId);

    // New methods go at the end: the transaction codes of the ones above follow their order.

    /** Removes several tasks in one call. Returns how many were removed. */
    int removeTasks(in int[] taskIds);

    /**
     * Sends task changes to {@code callback} until it is unregistered or its process dies.
     * Registering the same callback twice is harmless.
     */
    boolean registerTaskStackCallback(ITaskStackCallback callback);

    boolean unregisterTaskStackCallback(ITaskStackCallback callback);

    /**
     * Opens a recent task in split screen; the user then picks the other app. {@code side} is 0 for
     * top or left, 1 for bottom or right. False when this device has no way to do it; ask
     * getSupportedFeatures for "split_screen" before showing a button.
     */
    boolean startTaskInSplitScreen(int taskId, int side);

    /** The optional features that work on this device: "split_screen", "task_events". */
    List<String> getSupportedFeatures();
}
