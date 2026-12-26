package af.shizuku.server;

/** Task changes, sent to an app that registered through {@link ITaskManagerPlus}. */
oneway interface ITaskStackCallback {
    /** Something about the task list changed; read it again if you show it. */
    void onTaskStackChanged() = 1;

    /** A task of your own user came to the front. */
    void onTaskMovedToFront(int taskId) = 2;

    void onTaskRemoved(int taskId) = 3;

    /** A new screenshot of the task is ready for getTaskThumbnail. */
    void onTaskSnapshotChanged(int taskId) = 4;
}
