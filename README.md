# Shizuku+-API

Shizuku+-API is an enhanced, developer-friendly version of the Shizuku API. It provides a modernized interface for interacting with [Shizuku+](https://github.com/thejaustin/ShizukuPlus), while maintaining full backward compatibility with standard Shizuku and Sui servers.

## ✨ Key Features (Plus Upgrades)

Shizuku+-API eliminates the boilerplate associated with standard Shizuku development:

*   **Synchronous Shell Execution**: No more managing `InputStream`, `ErrorStream`, and threads. Get a clean `CommandResult` in one line.
*   **High-Level Utilities**: Dedicated classes for managing **System Settings**, **Package Installation**, and **System Overlays (RRO)**.
*   **Dhizuku (Device Owner) Integration**: Directly access the `DevicePolicyManager` binder while Dhizuku Mode is on in Shizuku+.
*   **Universal Compatibility**: Automatically detects if the server is Shizuku+ or standard Shizuku. Uses direct AIDL stubs for Plus servers; falls back to `Shizuku.newProcess` shell execution on standard Shizuku.

## 🚀 Plus API Features

Extra interfaces that stock Shizuku doesn't have. They only work on Shizuku+, and the ones marked experimental are off until the user turns them on, so always check for `null` or `false`. [Feature status](https://github.com/thejaustin/ShizukuPlus/blob/master/docs/feature-status.md) says how finished each one is.

| API | What it does | Good to know |
|---|---|---|
| **Storage proxy** | Opens files in shared storage and installed APKs | Other apps' private data is off by default. The user has to turn it on in Developer options, and `/data/data/` also needs root. |
| **Network & DNS governor** | Sets Private DNS, limits an app's background data on metered networks | Not a firewall. |
| **Process control** (Activity Manager Plus) | Kills apps, sets standby buckets | Core system apps are refused. |
| **Intelligence Bridge** (AI Core Plus), experimental | Pixel colors, layer captures and system context for AI tools | NPU scheduling isn't supported; the call says so. |
| **Window Manager Plus**, experimental | Free-form resizing, the Bubble Bar, keeping overlays alive | |
| **System theming bridge** (Overlay Manager Plus), experimental | Turns system overlays on and off without root | Hex Installer theming is still reported as not working. |
| **VM Manager**, experimental | Virtual machines through Android's virtualization framework (AVF) | Not working yet. Needs AVF in the phone's firmware. |
| **Continuity Bridge**, experimental | Hands tasks from one Shizuku+ device to another | Not working yet. |

### Task Manager Plus (Recents)
Read and control the recent-tasks list, for launchers and replacement recents screens.
*   **Capabilities**: List recent tasks, read task thumbnails, bring a task to the front, remove a task.
*   **Feature flag**: `task_manager_plus` (on by default); scope: `activity_manager`.
*   **Bundle keys**: `Tasks.KEY_TASK_IDS` (`int[]`), `Tasks.KEY_COMPONENTS` (`String[]`, parallel), `Tasks.KEY_BUFFER` (`HardwareBuffer`).

```java
Bundle recents = ShizukuPlusAPI.Tasks.getRecentTasks(20, 0);
int[] ids = recents.getIntArray(ShizukuPlusAPI.Tasks.KEY_TASK_IDS);
String[] components = recents.getStringArray(ShizukuPlusAPI.Tasks.KEY_COMPONENTS);
if (ids != null && ids.length > 0) {
    HardwareBuffer thumb = ShizukuPlusAPI.Tasks.getTaskThumbnail(ids[0]); // close() when done
    ShizukuPlusAPI.Tasks.startTaskFromRecents(ids[0], null);
}
```

## 🚀 Getting Started

### Add dependency

Add the following to your `build.gradle`:

Shizuku+-API is published through [JitPack](https://jitpack.io/#thejaustin/ShizukuPlus-API). Each library is its own module:

```gradle
repositories {
    maven { url 'https://jitpack.io' }
}

dependencies {
    def shizukuPlus = '13.2.0-plus'
    implementation "com.github.thejaustin.ShizukuPlus-API:api:$shizukuPlus"
    implementation "com.github.thejaustin.ShizukuPlus-API:provider:$shizukuPlus" // ShizukuProvider for the manifest
}
```

`api` brings in `aidl` and `shared` itself. Any tag or commit of this repository can be used as the version; JitPack builds only the library modules (see `jitpack.yml`), so the demo app and `rish` are not part of the published set.

The [Shizuku+ app](https://github.com/thejaustin/ShizukuPlus) builds against this repository as a pinned source submodule rather than through JitPack.

## 🛠️ Usage Examples

### 1. Unified Shell
Execute any command and get the output synchronously (call off the main thread):
```java
// String shorthand
ShizukuPlusAPI.CommandResult result = ShizukuPlusAPI.executeShell("whoami");
if (result.isSuccess()) {
    Log.d("API", "Output: " + result.output);
}

// Explicit arg array (preferred — avoids shell-quoting issues)
ShizukuPlusAPI.CommandResult result2 = ShizukuPlusAPI.executeShell(
    new String[]{"pm", "list", "packages", "-3"});
```

### 2. System Settings
Easily read or modify `system`, `secure`, and `global` settings:
```java
ShizukuPlusAPI.Settings.putSecure("now_bar_enabled", "1");
String scale = ShizukuPlusAPI.Settings.getSystem("font_scale");
```

### 3. Advanced Window Control
Force an app into free-form mode even if restricted by its manifest:
```java
ShizukuPlusAPI.WindowManager.forceResizable("com.example.app", true);
```

### 4. Storage Access
Access a file in an app's private data directory (needs root, and the user has to allow private app data in Developer options):
```java
ParcelFileDescriptor pfd = ShizukuPlusAPI.StorageProxy.openFile(
    "/data/data/com.example.app/files/config.json",
    ParcelFileDescriptor.MODE_READ_ONLY);
```

## 🔄 Compatibility

Shizuku+-API dispatches through the AIDL stub (`IShizukuService`) when a Plus
server is detected, giving direct typed access to all Plus interfaces with no
magic transaction codes. On a standard Shizuku server the shell helpers fall
back to `Shizuku.newProcess`; Plus-only AIDL features return `null`/`false`.

**Result**: Your app works everywhere, but gets richer capabilities on Shizuku+.

## 📱 Documentation & Original API
For the core logic, `UserService` documentation, and AIDL definitions, please refer to the original [Shizuku-API](https://github.com/RikkaApps/Shizuku-API) repository. Shizuku+-API includes all original `rikka.shizuku.Shizuku` methods.

## 📃 License
[MIT License](LICENSE)
