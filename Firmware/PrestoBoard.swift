#if canImport(FirmwareBSP)
    import FirmwareBSP
#endif

public struct DisplaySize: Equatable, Sendable {
    public let width: Int
    public let height: Int

    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }
}

public struct BoardSpecification: Equatable, Sendable {
    public let displaySize: DisplaySize
    public let ledCount: Int

    public init(displaySize: DisplaySize, ledCount: Int) {
        self.displaySize = displaySize
        self.ledCount = ledCount
    }
}

public struct PrestoBoard: Sendable {
    public init() {}

    public var frameBuffer: FrameBuffer? {
        guard let pixels = presto_framebuffer() else {
            return nil
        }

        return FrameBuffer(
            width: Int(presto_display_width()),
            height: Int(presto_display_height()),
            pixels: pixels
        )
    }

    public var specification: BoardSpecification {
        BoardSpecification(
            displaySize: DisplaySize(
                width: Int(presto_display_width()),
                height: Int(presto_display_height())
            ),
            ledCount: Int(presto_led_count())
        )
    }

    public func initialize() {
        presto_init()
    }

    public func setBacklight(_ value: UInt8) {
        presto_backlight_set(value)
    }

    public func fill(_ color: Color) {
        presto_display_fill_rgb565(color.rgb565)
    }

    public func setAllLEDs(_ color: Color) {
        presto_led_set_all_rgb(color.red, color.green, color.blue)
    }

    public func setLED(index: Int, color: Color) {
        guard let index = UInt8(exactly: index) else {
            return
        }

        presto_led_set_rgb(index, color.red, color.green, color.blue)
    }

    public func pollTouch() -> TouchPoint? {
        let raw = presto_touch_read()
        guard raw.isTouching else {
            return nil
        }

        return TouchPoint(
            x: Int(raw.x),
            y: Int(raw.y),
            pressure: raw.pressure
        )
    }

    public func tone(frequencyHz: UInt32, durationMs: UInt32) {
        presto_speaker_tone(frequencyHz, durationMs)
    }

    public func delay(milliseconds: UInt32) {
        presto_delay_ms(milliseconds)
    }

    public func initializeWiFi() -> Bool {
        presto_wifi_init() == 0
    }

    public func pollWiFi() {
        presto_wifi_poll()
    }

    public func connectWiFi(ssid: String, password: String, timeoutMs: UInt32 = 15_000)
        -> WiFiLinkStatus
    {
        let rawValue = ssid.withCString { ssidCString in
            password.withCString { passwordCString in
                presto_wifi_connect(ssidCString, passwordCString, timeoutMs)
            }
        }

        return WiFiLinkStatus(rawValue: rawValue)
    }

    public func wifiLinkStatus() -> WiFiLinkStatus {
        WiFiLinkStatus(rawValue: presto_wifi_link_status())
    }

    public func logWiFiUpStatus() {
        presto_wifi_log_up_status()
    }
}
