enum WiFiConfiguration {
    #if PRESTO_WIFI_FROM_ENV
        static let ssid = BuildWiFiConfiguration.ssid
        static let password = BuildWiFiConfiguration.password
        static let connectionTimeoutMilliseconds = BuildWiFiConfiguration
            .connectionTimeoutMilliseconds
    #else
        static let ssid = ""
        static let password = ""
        static let connectionTimeoutMilliseconds: UInt32 = 15_000
    #endif

    static var isConfigured: Bool {
        !ssid.isEmpty
    }
}
