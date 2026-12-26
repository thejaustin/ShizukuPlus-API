package af.shizuku.server;

interface INetworkGovernorPlus {
    /**
     * Set the system-wide Private DNS mode and hostname.
     */
    boolean setPrivateDns(String mode, String hostname);

    /**
     * Block or allow a package's background data on metered networks (Android's per-app
     * "Background data" switch). It is not a firewall: the app keeps Wi-Fi and foreground access.
     */
    boolean restrictAppNetwork(String packageName, boolean restricted);

    /**
     * Get the current network restriction state for a package.
     */
    boolean isAppNetworkRestricted(String packageName);
}
