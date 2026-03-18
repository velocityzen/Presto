public struct Color: Equatable, Sendable {
    public let red: UInt8
    public let green: UInt8
    public let blue: UInt8

    public init(red: UInt8, green: UInt8, blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    public var rgb565: UInt16 {
        let r = UInt16(red >> 3) << 11
        let g = UInt16(green >> 2) << 5
        let b = UInt16(blue >> 3)
        return (r | g | b).byteSwapped
    }
}

extension Color {
    public static let black = Color(red: 0, green: 0, blue: 0)
    public static let white = Color(red: 255, green: 255, blue: 255)
    public static let cyan = Color(red: 0, green: 255, blue: 255)
    public static let orange = Color(red: 255, green: 128, blue: 0)
    public static let gray = Color(red: 104, green: 112, blue: 128)
    public static let green = Color(red: 64, green: 200, blue: 96)
    public static let pimoroniBlue = Color(red: 0, green: 115, blue: 255)
    public static let red = Color(red: 220, green: 48, blue: 48)
}
