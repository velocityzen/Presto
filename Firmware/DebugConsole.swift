#if canImport(FirmwareBSP)
    import FirmwareBSP
#endif

public enum DebugConsole {
    public static func write(_ message: StaticString) {
        presto_debug_write(message.utf8Start, UInt32(message.utf8CodeUnitCount))
    }

    public static func log(_ message: StaticString) {
        presto_debug_write_line(message.utf8Start, UInt32(message.utf8CodeUnitCount))
    }
}
